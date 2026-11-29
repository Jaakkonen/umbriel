#!/usr/bin/env bash
# keyboard_focused follows the seat, not activation: the overview takes the keyboard.
set -euo pipefail
source "$UMBRIEL_HARNESS_LIB"
readonly LOG="$UMBRIEL_RUNTIME_DIR/ipc-keyboard-focus.log"
readonly EVENTS="$UMBRIEL_RUNTIME_DIR/ipc-keyboard-focus.jsonl"

expect() {
  "$UMBRIEL" windows --json | jq -e --argjson want "$1" '.[0].keyboard_focused == $want' > /dev/null
  for _ in $(seq 40); do
    jq -s -e --argjson want "$1" '[.[] | select(.event == "windows")] | last | .data[0].keyboard_focused == $want' \
      "$EVENTS" > /dev/null 2>&1 && return 0
    sleep 0.05
  done
  echo "windows event did not report keyboard_focused=$1"
  return 1
}

"$UMBRIEL_SEAT_LOG_CLIENT" ipc-keyboard-focus > "$LOG" 2>&1 &
await_events "$LOG" keyboard-enter 1
"$UMBRIEL" subscribe windows > "$EVENTS" &
expect true

"$UMBRIEL" msg overview-open > /dev/null
await_events "$LOG" keyboard-leave 1
expect false

"$UMBRIEL" msg overview-close > /dev/null
await_events "$LOG" keyboard-enter 2
expect true
echo "keyboard_focused follows the seat"
