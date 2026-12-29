using System.Diagnostics;
using System.IO.Pipes;
using System.Text;
using System.Text.Json;

namespace Astra.Core;

public enum ProbeMode { Normal, Silent, Hang, Crash, Stale }

// One object owns at most one probe. RunAsync completes after process cleanup.
public sealed class ProbeSession
{
    private TaskCompletionSource? stop;
    public void Stop() => Volatile.Read(ref stop)?.TrySetResult();

    public async Task RunAsync(Action<string> log, ProbeMode mode = ProbeMode.Normal)
    {
        var request = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        if (Interlocked.CompareExchange(ref stop, request, null) != null)
            throw new InvalidOperationException("Already active");

        try
        {
            await RunProbeAsync(request.Task, log, mode).ConfigureAwait(false);
        }
        finally
        {
            Interlocked.Exchange(ref stop, null);
        }
    }

    private static async Task RunProbeAsync(Task stop, Action<string> log, ProbeMode mode)
    {
        var id = Guid.NewGuid().ToString("N");
        using var pipe = new NamedPipeServerStream("astra-" + id, PipeDirection.InOut, 1,
            PipeTransmissionMode.Byte, PipeOptions.Asynchronous | PipeOptions.CurrentUserOnly);
        var dir = AppContext.BaseDirectory;
        var start = new ProcessStartInfo(Path.Combine(dir, "AutoHotkey32.exe"))
        {
            UseShellExecute = false,
            ArgumentList = { "/ErrorStdOut", Path.Combine(dir, "Probe.ahk"), id, mode.ToString() }
        };
        using var child = Process.Start(start) ?? throw new IOException("Cannot start probe");
        try
        {
            log($"Starting PID {child.Id}");
            var exit = child.WaitForExitAsync();
            var timeout = TimeSpan.FromSeconds(3);
            using var startup = new CancellationTokenSource();
            var connect = pipe.WaitForConnectionAsync(startup.Token);
            if (await Task.WhenAny(connect, stop, exit).WaitAsync(timeout) != connect)
            {
                startup.Cancel();
                if (stop.IsCompleted) return;
                throw new IOException($"Probe exited before connection: {child.ExitCode}");
            }
            await connect;
            using var reader = new StreamReader(pipe, Encoding.UTF8, false, 1024, true);

            async Task Send(string action)
            {
                log("C# -> " + action);
                var frame = JsonSerializer.Serialize(new { v = 1, id, action });
                await pipe.WriteAsync(Encoding.UTF8.GetBytes(frame + "\n")).AsTask().WaitAsync(timeout);
            }

            async Task<string> Receive()
            {
                while (true)
                {
                    var line = await reader.ReadLineAsync() ?? throw new EndOfStreamException("Probe disconnected");
                    using var doc = JsonDocument.Parse(line);
                    var frame = doc.RootElement;
                    if (frame.GetProperty("id").GetString() != id) continue;
                    if (frame.GetProperty("v").GetInt32() != 1) throw new InvalidDataException();
                    var action = frame.GetProperty("action").GetString() ?? throw new InvalidDataException();
                    log("AHK -> " + action);
                    return action;
                }
            }

            async Task Expect(string action)
            {
                if (await Receive().WaitAsync(timeout) != action)
                    throw new InvalidDataException("Expected " + action);
            }

            await Expect("ready");
            if (stop.IsCompleted) return;
            await Send("start");
            await Expect("started");
            var reply = Receive();
            if (await Task.WhenAny(stop, reply) == reply)
                throw new InvalidDataException("Unexpected response: " + await reply);
            await Send("stop");
            if (await reply.WaitAsync(timeout) != "stopped") throw new InvalidDataException();
            await exit.WaitAsync(timeout);
            if (child.ExitCode != 0) throw new IOException($"Exit code {child.ExitCode}");
        }
        finally
        {
            if (!child.HasExited)
            {
                child.Kill(entireProcessTree: true);
                await child.WaitForExitAsync();
                log("Forced stop");
            }
            log("Exited");
        }
    }
}
