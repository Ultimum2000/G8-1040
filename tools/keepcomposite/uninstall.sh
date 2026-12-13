#!/bin/bash
# Stops and removes keepcomposite for the current user. No sudo.
set -uo pipefail
LABEL=org.g8hackintosh.keepcomposite
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null && echo "Stopped $LABEL." || echo "$LABEL was not running."
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist" "$HOME/Library/G8Tools/keepcomposite"
rmdir "$HOME/Library/G8Tools" 2>/dev/null || true
echo "Removed the LaunchAgent and the binary. Logs in ~/Library/Logs/keepcomposite*.log are left in place."
