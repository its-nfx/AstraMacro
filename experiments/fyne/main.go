package main

import (
	"context"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"

	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/app"
	"fyne.io/fyne/v2/canvas"
	"fyne.io/fyne/v2/container"
	"fyne.io/fyne/v2/theme"
	"fyne.io/fyne/v2/widget"
	"golang.design/x/hotkey"
)

func main() {
	exe, err := os.Executable()
	if err != nil {
		panic(err)
	}
	dir := filepath.Dir(exe)
	a := app.NewWithID("io.astramacro.fyne-probe")
	a.Settings().SetTheme(newTheme(dir))
	w := a.NewWindow("Astra · Fyne connection test")
	w.SetPadded(false)
	w.Resize(fyne.NewSize(720, 400))
	w.CenterOnScreen()
	setup(w, dir)
	w.ShowAndRun()
}

func setup(w fyne.Window, dir string) {
	pid, status, elapsed := text("—"), text("Idle"), text("00:00")
	dot := canvas.NewCircle(muted)
	hint := text("Start a test session for up to 60 seconds.")
	hint.Color = blue
	recent, history := widget.NewLabel(""), widget.NewLabel("")
	recent.TextStyle.Monospace = true
	history.TextStyle.Monospace = true
	scroll := container.NewVScroll(history)
	var lines []string
	log := func(s string) {
		lines = append(lines, time.Now().Format("15:04:05")+"   "+s)
		lines = lines[max(0, len(lines)-150):]
		recent.SetText(strings.Join(lines[max(0, len(lines)-4):], "\n"))
		history.SetText(strings.Join(lines, "\n"))
		scroll.ScrollToBottom()
	}
	state := func(name, msg string) {
		status.Text = name
		status.Refresh()
		dot.FillColor = muted
		switch name {
		case "Running":
			dot.FillColor = rgb(0x59e0bb)
		case "Error":
			dot.FillColor = rgb(0xff8989)
		case "Starting", "Stopping":
			dot.FillColor = blue
		}
		dot.Refresh()
		hint.Text = msg
		hint.Refresh()
		log(msg)
	}
	log("Ready for a connection test.")
	start := widget.NewButtonWithIcon("Start   F1", theme.MediaPlayIcon(), nil)
	start.Importance = widget.HighImportance
	stop := widget.NewButtonWithIcon("Stop   F3", theme.MediaStopIcon(), nil)
	stop.Disable()
	closing := false
	var cancel context.CancelFunc
	stop.OnTapped = func() {
		if stop.Disabled() {
			return
		}
		stop.Disable()
		state("Stopping", "Waiting for the test worker to exit.")
		cancel()
	}
	w.SetCloseIntercept(func() {
		if cancel == nil {
			w.Close()
			return
		}
		closing = true
		stop.OnTapped()
	})
	start.OnTapped = func() {
		if cancel != nil {
			return
		}
		start.Disable()
		stop.Enable()
		state("Starting", "Connecting to AutoHotkey…")
		elapsed.Text = "00:00"
		elapsed.Refresh()
		ctx, end := context.WithCancel(context.Background())
		cancel = end
		key := hotkey.New(nil, hotkey.KeyF3)
		registered := key.Register() == nil
		connected := "Connected. Press F3 anywhere to stop."
		if !registered {
			connected = "Global F3 unavailable. Use Stop or press F3 in this window."
		}
		go func() {
			// All UI mutations run on Fyne's event thread.
			done := make(chan error, 1)
			go func() {
				done <- runProbe(ctx, dir, "normal", func(line string) {
					fyne.Do(func() {
						log(line)
						if value, ok := strings.CutPrefix(line, "Starting PID "); ok {
							pid.Text = value
							pid.Refresh()
						}
						if line == "AHK -> started" && !stop.Disabled() {
							state("Running", connected)
						}
					})
				})
			}()
			begin := time.Now()
			tick := time.NewTicker(time.Second)
			defer tick.Stop()
			for {
				select {
				case <-key.Keydown():
					fyne.Do(stop.OnTapped)
				case now := <-tick.C:
					seconds := int(now.Sub(begin).Round(time.Second) / time.Second)
					fyne.Do(func() {
						elapsed.Text = fmt.Sprintf("%02d:%02d", seconds/60, seconds%60)
						elapsed.Refresh()
						if seconds >= 60 {
							stop.OnTapped()
						}
					})
				case err := <-done:
					end()
					if registered {
						key.Unregister()
					}
					fyne.Do(func() {
						cancel = nil
						stop.Disable()
						start.Enable()
						pid.Text = "—"
						pid.Refresh()
						if err != nil {
							log(err.Error())
							state("Error", "Connection failed. See Logs and retry.")
						} else {
							state("Idle", "Test stopped. Ready to reconnect.")
						}
						if closing {
							w.Close()
						}
					})
					return
				}
			}
		}()
	}
	w.Canvas().SetOnTypedKey(func(e *fyne.KeyEvent) {
		switch e.Name {
		case fyne.KeyF1:
			start.OnTapped()
		case fyne.KeyF3:
			stop.OnTapped()
		}
	})
	session := container.NewBorder(container.NewVBox(heading("AHK connection", 14),
		container.NewGridWithColumns(2, field("Worker", text("AutoHotkey v2  ·  32-bit")), field("Process ID", pid)),
		heading("Recent activity", 13)), hint, nil, nil, panel(recent))
	logs := panel(scroll)
	logs.Hide()
	side := navigation(func(showLogs bool) {
		if showLogs {
			session.Hide()
			logs.Show()
			scroll.ScrollToBottom()
		} else {
			logs.Hide()
			session.Show()
		}
	})
	clock := container.NewHBox(container.NewCenter(container.NewGridWrap(fyne.NewSize(8, 8), dot)),
		container.NewCenter(status), pad(0, 6, container.NewCenter(elapsed)))
	bar := container.NewBorder(nil, nil, clock, container.NewHBox(start, stop))
	body := container.NewBorder(text("Test mode  ·  No game input"), bar, nil, nil, container.NewStack(session, logs))
	w.SetContent(container.NewStack(stars(), container.NewBorder(nil, nil, side, nil, pad(10, 12, body))))
}
