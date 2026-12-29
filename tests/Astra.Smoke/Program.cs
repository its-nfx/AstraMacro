using Astra.Core;
using System.Diagnostics;

var session = new ProbeSession();
var control = new ProbeSession();
var ready = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
var other = control.RunAsync(s => { if (s == "AHK -> started") ready.TrySetResult(); });
try
{
    await Task.WhenAny(other, ready.Task).WaitAsync(TimeSpan.FromSeconds(6));
    if (other.IsCompleted) await other;
    foreach (var mode in new[] { ProbeMode.Normal, ProbeMode.Normal, ProbeMode.Stale,
        ProbeMode.Silent, ProbeMode.Hang, ProbeMode.Crash, ProbeMode.Normal })
    {
        Console.WriteLine(mode);
        var started = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        int pid = 0;
        var events = new List<string>();
        var run = session.RunAsync(s =>
        {
            Console.WriteLine("  " + s);
            events.Add(s);
            if (s.StartsWith("Starting PID ")) pid = int.Parse(s.Split(' ')[2]);
            if (s == "AHK -> started") started.TrySetResult();
        }, mode);
        if (await Task.WhenAny(run, started.Task) == started.Task && mode != ProbeMode.Crash)
        {
            try { await session.RunAsync(Console.WriteLine); throw new Exception("Duplicate start"); }
            catch (InvalidOperationException e) when (e.Message == "Already active") { }
            session.Stop();
        }
        try
        {
            await run;
            if (mode is not (ProbeMode.Normal or ProbeMode.Stale) || !events.Contains("AHK -> stopped")
                || events.Contains("Forced stop")) throw new Exception("Wrong shutdown");
        }
        catch (TimeoutException) when (mode is ProbeMode.Silent or ProbeMode.Hang && events.Contains("Forced stop")) { }
        catch (IOException) when (mode == ProbeMode.Crash && started.Task.IsCompleted) { }
        if (pid == 0 || other.IsCompleted) throw new Exception("Control failed");
        try { using var leaked = Process.GetProcessById(pid); throw new Exception("Process leaked"); }
        catch (ArgumentException) { }
    }
}
finally
{
    control.Stop();
    await other;
}
Console.WriteLine("PASS");
