package main

import "testing"

// Real gamepolicyctl output from macOS 15.8.1 with Xcode 16.4.
func TestParseState(t *testing.T) {
	const auto = "\nGame mode enablement policy is currently automatic. The system must meet all specified requirements to enable game mode.\n"
	const forced = "\nGame mode enablement policy is currently disabled. Game mode is forced always "
	tests := []struct {
		name, out string
		want      state
		wantErr   bool
	}{
		{"forced on", "Game mode is \x1b[0;32mon\x1b[0;0m.\x1b[0;33m\x1b[0;0m" + forced + "on.\n", state{on: true}, false},
		{"forced off", "Game mode is \x1b[0;31moff\x1b[0;0m.\x1b[0;33m\x1b[0;0m" + forced + "off.\n", state{}, false},
		{"automatic, off", "Game mode is \x1b[0;31moff\x1b[0;0m.\x1b[0;33m\x1b[0;0m" + auto, state{auto: true}, false},
		{"unknown", "something else", state{}, true},
	}
	for _, tt := range tests {
		got, err := parseState(tt.out)
		if got != tt.want || (err != nil) != tt.wantErr {
			t.Errorf("%s: got %+v, %v; want %+v, error %v", tt.name, got, err, tt.want, tt.wantErr)
		}
	}
}
