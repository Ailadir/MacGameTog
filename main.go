// gamemode-tray: a macOS menu-bar button for Game Mode.
//
// Left click turns Game Mode on or off, right click opens the menu.
// It drives Apple's `gamepolicyctl`, which ships with Xcode.
package main

import (
	"context"
	_ "embed"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"regexp"
	"strings"
	"syscall"
	"time"

	"fyne.io/systray"
)

// Game Mode can also change without us (a full-screen game, the terminal).
const pollEvery = 3 * time.Second

var (
	//go:embed icons/on.png
	iconOn []byte
	//go:embed icons/off.png
	iconOff []byte

	ansi   = regexp.MustCompile(`\x1b\[[0-9;]*m`)
	tapped = make(chan struct{}, 1)
)

type state struct {
	on   bool // Game Mode is active right now
	auto bool // macOS decides, nothing is forced
}

func main() {
	systray.SetOnTapped(func() { // runs on the UI thread, so only signal here
		select {
		case tapped <- struct{}{}:
		default:
		}
	})
	systray.Run(onReady, restoreAuto)
	restoreAuto() // Quit returns here without calling onExit
}

func onReady() {
	mStatus := systray.AddMenuItem("", "")
	mStatus.Disable()
	systray.AddSeparator()
	mAuto := systray.AddMenuItemCheckbox("Automatic (macOS decides)", "", false)
	systray.AddSeparator()
	mQuit := systray.AddMenuItem("Quit", "")

	sig := make(chan os.Signal, 1)
	signal.Notify(sig, syscall.SIGTERM, syscall.SIGINT, syscall.SIGHUP)

	var shown string
	refresh := func() {
		s, err := readState()
		if key := fmt.Sprint(s, err); key != shown {
			shown = key
			show(s, err, mStatus, mAuto)
		}
	}
	// change applies a policy; a failure stays visible until the next poll.
	change := func(policy string) {
		if err := setPolicy(policy); err != nil {
			shown = ""
			show(state{}, err, mStatus, mAuto)
			return
		}
		refresh()
	}

	refresh()
	go func() {
		tick := time.NewTicker(pollEvery)
		for {
			select {
			case <-tick.C:
				refresh()
			case <-tapped:
				if s, _ := readState(); s.on {
					change("off")
				} else {
					change("on")
				}
			case <-mAuto.ClickedCh:
				change("auto")
			case <-mQuit.ClickedCh:
				systray.Quit()
				return
			case <-sig:
				systray.Quit()
				return
			}
		}
	}()
}

func show(s state, err error, mStatus, mAuto *systray.MenuItem) {
	title, text := "", "Game Mode: off"
	switch {
	case err != nil:
		title, text = "!", err.Error()
	case s.on:
		text = "Game Mode: on"
	}
	if s.on {
		systray.SetIcon(iconOn)
	} else {
		systray.SetTemplateIcon(iconOff, iconOff)
	}
	systray.SetTitle(title)
	systray.SetTooltip(text)
	mStatus.SetTitle(text)
	if s.auto {
		mAuto.Check()
	} else {
		mAuto.Uncheck()
	}
}

// restoreAuto keeps us from leaving Game Mode forced on or off with no button to undo it.
func restoreAuto() { _ = setPolicy("auto") }

func setPolicy(policy string) error {
	_, err := gamepolicyctl("set", policy)
	return err
}

func readState() (state, error) {
	out, err := gamepolicyctl("status")
	if err != nil {
		return state{}, err
	}
	return parseState(out)
}

func parseState(out string) (state, error) {
	out = ansi.ReplaceAllString(out, "")
	s := state{
		on:   strings.Contains(out, "Game mode is on"),
		auto: strings.Contains(out, "policy is currently automatic"),
	}
	if !s.on && !strings.Contains(out, "Game mode is off") {
		return state{}, errors.New("unexpected gamepolicyctl output")
	}
	return s, nil
}

// gamepolicyctl runs the first copy that works. A copy from another Xcode
// version can fail to load on this macOS, so a failure moves on to the next.
func gamepolicyctl(args ...string) (string, error) {
	home, _ := os.UserHomeDir()
	err := errors.New("gamepolicyctl not found (install Xcode)")
	for _, bin := range []string{
		"/Applications/Xcode.app/Contents/Developer/usr/bin/gamepolicyctl",
		filepath.Join(home, ".local", "bin", "gamepolicyctl"),
	} {
		if _, statErr := os.Stat(bin); statErr != nil {
			continue
		}
		ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		out, runErr := exec.CommandContext(ctx, bin, append([]string{"game-mode"}, args...)...).Output()
		cancel()
		if runErr == nil {
			return string(out), nil
		}
		err = fmt.Errorf("gamepolicyctl failed: %w", runErr)
	}
	return "", err
}
