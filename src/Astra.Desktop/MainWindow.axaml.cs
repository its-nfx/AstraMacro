using System.Diagnostics;
using System.Runtime.InteropServices;
using Astra.Core;
using Avalonia.Controls;
using Avalonia.Input;
using Avalonia.Media;
using Avalonia.Threading;

namespace Astra.Desktop;

public partial class MainWindow : Window
{
    private readonly ProbeSession session = new();
    private readonly Stopwatch clock = new();
    private readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromSeconds(1) };
    private readonly Queue<string> lines = new();
    private bool closing, registered, stopping;
    private nint handle;

    [DllImport("user32.dll")]
    private static extern bool RegisterHotKey(nint hwnd, int id, uint modifiers, uint key);
    [DllImport("user32.dll")]
    private static extern bool UnregisterHotKey(nint hwnd, int id);

    public MainWindow()
    {
        InitializeComponent();
        SessionTab.Click += (_, _) => ShowLogs(false);
        LogsTab.Click += (_, _) => ShowLogs(true);
        Start.Click += async (_, _) => await Run();
        Stop.Click += (_, _) => RequestStop();
        KeyDown += (_, e) => { if (e.Key == Key.F3) RequestStop(); };
        Win32Properties.AddWndProcHookCallback(this, OnMessage);
        Closing += (_, e) =>
        {
            if (Start.IsEnabled) return;
            e.Cancel = true;
            closing = true;
            RequestStop();
        };
        timer.Tick += (_, _) =>
        {
            Elapsed.Text = clock.Elapsed.ToString(@"mm\:ss");
            if (clock.Elapsed.TotalSeconds >= 60) RequestStop();
        };
        Log("Ready for a connection test.");
    }

    private nint OnMessage(nint hwnd, uint msg, nint wParam, nint lParam, ref bool handled)
    {
        if (msg == 0x0312 && wParam == 305)
        {
            handled = true;
            RequestStop();
        }
        return 0;
    }

    private void ShowLogs(bool logs)
    {
        SessionPanel.IsVisible = !logs;
        LogsPanel.IsVisible = logs;
        SessionTab.Classes.Set("active", !logs);
        LogsTab.Classes.Set("active", logs);
        if (logs) Scroll.ScrollToEnd();
    }

    private void Log(string message)
    {
        lines.Enqueue($"{DateTime.Now:HH:mm:ss}   {message}");
        if (lines.Count > 150) lines.Dequeue();
        Recent.Text = string.Join(Environment.NewLine, lines.TakeLast(4));
        History.Text = string.Join(Environment.NewLine, lines);
        Scroll.ScrollToEnd();
    }

    private void State(string state, string color, string hint)
    {
        Status.Text = state;
        Dot.Fill = Brush.Parse(color);
        Hint.Text = hint;
        Log(hint);
    }

    private void RequestStop()
    {
        if (!Stop.IsEnabled) return;
        stopping = true;
        Stop.IsEnabled = false;
        State("Stopping", "#FFCA74", "Waiting for the test worker to exit.");
        session.Stop();
    }

    private async Task Run()
    {
        if (!Start.IsEnabled) return;
        Start.IsEnabled = false;
        Stop.IsEnabled = true;
        stopping = false;
        Elapsed.Text = "00:00";
        handle = TryGetPlatformHandle()!.Handle;
        registered = RegisterHotKey(handle, 305, 0x4000, 0x72);
        State("Starting", "#65ACFF", "Connecting to AutoHotkey…");
        clock.Restart();
        timer.Start();
        try
        {
            await session.RunAsync(message => Dispatcher.UIThread.Post(() =>
            {
                Log(message);
                if (message.StartsWith("Starting PID ")) Pid.Text = message[13..];
                if (message == "AHK -> started" && !stopping)
                    State("Running", "#59E0BB", registered
                        ? "Connected. Press F3 anywhere to stop."
                        : "Global F3 unavailable. Use Stop or press F3 in this window.");
            }));
            State("Idle", "#92A5BD", "Test stopped. Ready to reconnect.");
        }
        catch (Exception ex)
        {
            State("Error", "#FF8989", $"Connection failed ({ex.GetType().Name}). See Logs and retry.");
        }
        finally
        {
            if (registered) UnregisterHotKey(handle, 305);
            timer.Stop();
            clock.Stop();
            Pid.Text = "—";
            Stop.IsEnabled = false;
            Start.IsEnabled = true;
            if (closing) Close();
        }
    }
}
