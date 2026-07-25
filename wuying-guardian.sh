#!/bin/zsh
set -u

# Wuying Guardian v2.1 (Simple)
# Exact design:
# - If the Mac has been idle for 30 minutes, ask Wuying to quit.
# - Wuying then shows its own official exit countdown.
# - If nobody cancels, the client exits and the existing 5-minute
#   disconnect-to-sleep policy takes over.
# - No separate Guardian notification.
# - No special behaviour for screen lock or display sleep.

IDLE_LIMIT_SECONDS="${IDLE_LIMIT_SECONDS:-1800}"   # 30 minutes
WUYING_BUNDLE_ID="com.aliyun.wuying.osx"

STATE_DIR="$HOME/Library/Application Support/WuyingGuardian"
LOG_DIR="$HOME/Library/Logs"
LOG_FILE="$LOG_DIR/WuyingGuardian.log"

TRIGGER_FILE="$STATE_DIR/quit-triggered"
PAUSE_UNTIL_FILE="$STATE_DIR/pause-until"

mkdir -p "$STATE_DIR" "$LOG_DIR"

log() {
  printf '%s %s\n' "$(/bin/date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG_FILE"
}

# Optional timed pause. The file contains a Unix timestamp.
if [[ -f "$PAUSE_UNTIL_FILE" ]]; then
  pause_until="$(/bin/cat "$PAUSE_UNTIL_FILE" 2>/dev/null || true)"
  now="$(/bin/date +%s)"

  if [[ "$pause_until" =~ ^[0-9]+$ ]]; then
    if (( now < pause_until )); then
      exit 0
    fi
    log "Pause expired; monitoring resumed."
  else
    log "Pause file contained invalid data; removing and resuming monitoring."
  fi

  /bin/rm -f "$PAUSE_UNTIL_FILE"
fi

# HIDIdleTime is in nanoseconds.
idle_ns=$(
  /usr/sbin/ioreg -r -c IOHIDSystem -d 1 2>/dev/null |
  /usr/bin/sed -n 's/.*"HIDIdleTime" = \([0-9][0-9]*\).*/\1/p' |
  /usr/bin/head -n 1
)

if [[ -z "$idle_ns" ]]; then
  log "ERROR: Could not read HIDIdleTime."
  exit 1
fi

idle_seconds=$(( idle_ns / 1000000000 ))

# Fresh keyboard/mouse activity re-arms Guardian.
if (( idle_seconds < IDLE_LIMIT_SECONDS )); then
  if [[ -e "$TRIGGER_FILE" ]]; then
    /bin/rm -f "$TRIGGER_FILE"
    log "User activity detected; Guardian re-armed."
  fi
  exit 0
fi

# Trigger only once during each continuous idle period.
if [[ -e "$TRIGGER_FILE" ]]; then
  exit 0
fi

is_running_output=$(
  /usr/bin/osascript -e 'application id "com.aliyun.wuying.osx" is running' 2>&1
)
is_running_status=$?

if (( is_running_status != 0 )); then
  log "ERROR: Could not determine if Wuying is running: ${is_running_output}"
  exit 1
fi

if [[ "$is_running_output" != "true" ]]; then
  exit 0
fi

# If a cloud PC is connected, Wuying displays its own official countdown.
# The user can still press Cancel. If no action is taken, the client exits
# and the configured disconnect-to-sleep policy takes over.
#
# TRIGGER_FILE is only set on a successful quit request, so a transient
# AppleScript failure gets retried on the next check instead of being
# silently skipped for the rest of the idle period.
if /usr/bin/osascript \
  -e 'tell application id "com.aliyun.wuying.osx" to quit' \
  >> "$LOG_FILE" 2>&1; then
  /usr/bin/touch "$TRIGGER_FILE"
  log "Idle for ${idle_seconds}s; requested Wuying client quit."
else
  log "ERROR: AppleScript quit request failed; will retry next check."
fi
