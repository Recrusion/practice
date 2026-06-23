package main

import (
	"fmt"
	"log"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"
)

func main() {
	gleamBinary := envOrDefault("GLEAM_BINARY", "gleam")
	gleamArgs := strings.Fields(envOrDefault("GLEAM_ARGS", "run -m practice"))

	workDir := envOrDefault("WORK_DIR", ".")
	restartDelay := time.Duration(envOrDefaultInt("RESTART_DELAY_MS", 1000)) * time.Millisecond

	log.Printf("practice gateway executor starting in %s", workDir)

	shutdown := make(chan os.Signal, 1)
	signal.Notify(shutdown, syscall.SIGINT, syscall.SIGTERM)

	for {
		cmd := exec.Command(gleamBinary, gleamArgs...)
		cmd.Dir = workDir
		cmd.Stdout = os.Stdout
		cmd.Stderr = os.Stderr
		cmd.Env = os.Environ()

		log.Printf("starting gleam process: %s %v", gleamBinary, gleamArgs)
		err := cmd.Start()
		if err != nil {
			log.Printf("failed to start gleam process: %v", err)
			select {
			case <-shutdown:
				log.Printf("executor shutdown requested")
				return
			case <-time.After(restartDelay):
				continue
			}
		}

		done := make(chan error, 1)
		go func() {
			done <- cmd.Wait()
		}()

		select {
		case <-shutdown:
			log.Printf("shutdown signal received, terminating gleam process")
			_ = cmd.Process.Signal(syscall.SIGTERM)
			select {
			case waitErr := <-done:
				log.Printf("gleam process exited: %v", waitErr)
			case <-time.After(5 * time.Second):
				_ = cmd.Process.Kill()
				log.Printf("gleam process killed after timeout")
			}
			return
		case waitErr := <-done:
			if waitErr != nil {
				log.Printf("gleam process crashed: %v", waitErr)
			} else {
				log.Printf("gleam process exited normally")
			}
		}

		select {
		case <-shutdown:
			log.Printf("executor shutdown requested")
			return
		case <-time.After(restartDelay):
			log.Printf("restarting gleam process")
		}
	}
}

func envOrDefault(name, fallback string) string {
	if value := os.Getenv(name); value != "" {
		return value
	}
	return fallback
}

func envOrDefaultInt(name string, fallback int) int {
	if value := os.Getenv(name); value != "" {
		var parsed int
		_, err := fmt.Sscanf(value, "%d", &parsed)
		if err == nil {
			return parsed
		}
	}
	return fallback
}

func init() {
	if exe, err := os.Executable(); err == nil {
		_ = filepath.Dir(exe)
	}
}
