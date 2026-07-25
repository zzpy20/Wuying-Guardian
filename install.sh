#!/bin/zsh
set -euo pipefail

LABEL="com.alan.wuying-guardian"
APP_DIR="$HOME/Library/Application Support/WuyingGuardian"
BIN_DIR="$HOME/.local/bin"
SCRIPT_PATH="$APP_DIR/wuying-guardian.sh"
CONTROL_PATH="$BIN_DIR/wuying-guardian-control"
PLIST_PATH="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG_DIR="$HOME/Library/Logs"
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)"

mkdir -p "$APP_DIR" "$BIN_DIR" "$HOME/Library/LaunchAgents" "$LOG_DIR"

cp "$SOURCE_DIR/wuying-guardian.sh" "$SCRIPT_PATH"
cp "$SOURCE_DIR/wuying-guardian-control" "$CONTROL_PATH"
chmod 755 "$SCRIPT_PATH" "$CONTROL_PATH"

# Remove old v2 state files that are no longer used.
rm -f "$APP_DIR/warning-shown"

cat > "$PLIST_PATH" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$LABEL</string>

  <key>ProgramArguments</key>
  <array>
    <string>/bin/zsh</string>
    <string>$SCRIPT_PATH</string>
  </array>

  <key>RunAtLoad</key>
  <true/>

  <key>StartInterval</key>
  <integer>15</integer>

  <key>ProcessType</key>
  <string>Background</string>

  <key>StandardOutPath</key>
  <string>$LOG_DIR/WuyingGuardian.launchd.log</string>

  <key>StandardErrorPath</key>
  <string>$LOG_DIR/WuyingGuardian.launchd-error.log</string>
</dict>
</plist>
PLIST

/usr/bin/plutil -lint "$PLIST_PATH"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"
launchctl enable "gui/$(id -u)/$LABEL"
launchctl kickstart -k "gui/$(id -u)/$LABEL"

echo
echo "Wuying Guardian v2.1 Simple installed."
echo "Action: quit Wuying after 30 minutes of Mac idle"
echo "Check interval: 15 seconds"
echo "No separate Guardian notification"
echo "No lock-screen trigger"
echo
echo "Status:"
"$CONTROL_PATH" status
