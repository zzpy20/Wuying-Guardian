#!/bin/zsh
set -euo pipefail

LABEL="com.alan.wuying-guardian"
PLIST_PATH="$HOME/Library/LaunchAgents/$LABEL.plist"
APP_DIR="$HOME/Library/Application Support/WuyingGuardian"
CONTROL_PATH="$HOME/.local/bin/wuying-guardian-control"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$PLIST_PATH" "$CONTROL_PATH"
rm -rf "$APP_DIR"

echo "Wuying Guardian has been uninstalled."
echo "Logs were kept in $HOME/Library/Logs/."
