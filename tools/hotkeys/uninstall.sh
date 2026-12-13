#!/bin/bash
# Stops and removes hotkey-agent for the current user. No sudo.
set -uo pipefail
LABEL=org.g8hackintosh.hotkey-agent
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null && echo "Stopped $LABEL." || echo "$LABEL was not running."
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist" "$HOME/Library/HotkeyTools/hotkey-agent"
rmdir "$HOME/Library/HotkeyTools" 2>/dev/null || true
echo "Removed the LaunchAgent and the binary. Logs in ~/Library/Logs/hotkey-agent*.log are left in place."
