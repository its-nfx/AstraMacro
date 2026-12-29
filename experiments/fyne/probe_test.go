package main

import (
	"context"
	"path/filepath"
	"slices"
	"testing"
	"time"
)

func TestProbe(t *testing.T) {
	dir, err := filepath.Abs("bin")
	if err != nil {
		t.Fatal(err)
	}
	for _, mode := range []string{"normal", "stale", "silent", "hang", "crash", "normal"} {
		t.Run(mode, func(t *testing.T) {
			ctx, cancel := context.WithTimeout(context.Background(), 6*time.Second)
			defer cancel()
			var lines []string
			err := runProbe(ctx, dir, mode, func(s string) {
				lines = append(lines, s)
				if s == "AHK -> started" && mode != "crash" {
					cancel()
				}
			})
			t.Log(lines, err)
			wantStop := mode == "normal" || mode == "stale"
			if (err == nil) != wantStop || slices.Contains(lines, "AHK -> stopped") != wantStop ||
				slices.Contains(lines, "Forced stop") != (mode == "silent" || mode == "hang") ||
				slices.Contains(lines, "AHK -> started") != (mode != "silent") || len(lines) == 0 || lines[len(lines)-1] != "Exited" {
				t.Fatal("unexpected session outcome")
			}
		})
	}
}
