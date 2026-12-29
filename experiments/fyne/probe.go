package main

import (
	"context"
	"crypto/rand"
	"encoding/json"
	"fmt"
	"os/exec"
	"path/filepath"
	"time"

	"github.com/Microsoft/go-winio"
	"golang.org/x/sys/windows"
)

const timeout = 3 * time.Second

// Field order matches the byte-level expectations of tests/Probe.ahk.
type frame struct {
	Version int    `json:"v"`
	ID      string `json:"id"`
	Action  string `json:"action"`
}

// runProbe owns exactly one test process. Cancel requests a graceful stop.
func runProbe(ctx context.Context, dir, mode string, log func(string)) error {
	user, err := windows.GetCurrentProcessToken().GetTokenUser()
	if err != nil {
		return err
	}
	var nonce [16]byte
	rand.Read(nonce[:])
	id := fmt.Sprintf("%x", nonce)
	server, err := winio.ListenPipe(`\\.\pipe\astra-`+id, &winio.PipeConfig{
		SecurityDescriptor: "D:P(A;;GA;;;" + user.User.Sid.String() + ")",
	})
	if err != nil {
		return err
	}
	defer server.Close()
	cmd := exec.Command(filepath.Join(dir, "AutoHotkey32.exe"), "/ErrorStdOut", filepath.Join(dir, "Probe.ahk"), id, mode)
	if err = cmd.Start(); err != nil {
		return err
	}
	log(fmt.Sprintf("Starting PID %d", cmd.Process.Pid))
	exited := make(chan struct{})
	go func() { cmd.Wait(); close(exited) }()
	defer func() {
		select {
		case <-exited:
		default:
			if cmd.Process.Kill() == nil {
				log("Forced stop")
			}
			<-exited
		}
		log("Exited")
	}()

	// Closing the listener interrupts Accept if the worker never connects.
	timer := time.AfterFunc(timeout, func() { server.Close() })
	cancel := context.AfterFunc(ctx, func() { server.Close() })
	conn, err := server.Accept()
	timer.Stop()
	cancel()
	if err != nil {
		if ctx.Err() != nil {
			return nil // Stop arrived before the pipe connection.
		}
		return err
	}
	defer conn.Close()
	conn.SetDeadline(time.Now().Add(timeout))
	decoder, encoder := json.NewDecoder(conn), json.NewEncoder(conn)
	expect := func(action string) error {
		for {
			var f frame
			if err := decoder.Decode(&f); err != nil {
				return err
			}
			if f.ID != id {
				continue
			}
			if f.Version != 1 || f.Action != action {
				return fmt.Errorf("expected %s", action)
			}
			if action != "stopped" {
				log("AHK -> " + action)
			}
			return nil
		}
	}
	send := func(action string) error {
		log("Go -> " + action)
		return encoder.Encode(frame{1, id, action})
	}
	if err = expect("ready"); err != nil {
		return err
	}
	if err = send("start"); err != nil {
		return err
	}
	if err = expect("started"); err != nil {
		return err
	}
	conn.SetDeadline(time.Time{})
	// Detect broken pipes even while the UI is waiting for Stop.
	reply := make(chan error, 1)
	go func() { reply <- expect("stopped") }()
	select {
	case err = <-reply:
		if err == nil {
			return fmt.Errorf("unsolicited stop")
		}
		return err
	case <-ctx.Done():
	}
	conn.SetDeadline(time.Now().Add(timeout))
	if err = send("stop"); err != nil {
		return err
	}
	if err = <-reply; err != nil {
		return err
	}
	log("AHK -> stopped")
	select {
	case <-exited:
		if !cmd.ProcessState.Success() {
			return fmt.Errorf("exit %d", cmd.ProcessState.ExitCode())
		}
		return nil
	case <-time.After(timeout):
		return fmt.Errorf("exit timeout")
	}
}
