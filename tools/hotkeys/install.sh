#!/bin/bash
# Installs hotkey-agent for the current user as a LaunchAgent. No sudo.
# Run from this folder:  bash install.sh
set -euo pipefail
cd "$(dirname "$0")"
LABEL=org.g8hackintosh.hotkey-agent
BIN_DIR="$HOME/Library/HotkeyTools"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
[ -x ./hotkey-agent ] || { echo "No ./hotkey-agent binary here. Run: bash build.sh"; exit 1; }

mkdir -p "$BIN_DIR" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
cp ./hotkey-agent "$BIN_DIR/hotkey-agent"
chmod 755 "$BIN_DIR/hotkey-agent"

cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$LABEL</string>
	<key>ProgramArguments</key>
	<array>
		<string>$BIN_DIR/hotkey-agent</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
	<key>ThrottleInterval</key>
	<integer>10</integer>
	<key>StandardErrorPath</key>
	<string>$HOME/Library/Logs/hotkey-agent-stderr.log</string>
</dict>
</plist>
PLIST
plutil -lint "$PLIST" >/dev/null
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Installed $BIN_DIR/hotkey-agent and started $LABEL."
echo
echo "Now grant it BOTH permissions in System Settings > Privacy & Security:"
echo "  1. Input Monitoring  - add $BIN_DIR/hotkey-agent and switch it on"
echo "  2. Accessibility     - add $BIN_DIR/hotkey-agent and switch it on"
echo "(Press Cmd+Shift+G in the file picker to type the path.)"
echo "Then restart it:  launchctl kickstart -k gui/$(id -u)/$LABEL"
echo "Log: ~/Library/Logs/hotkey-agent.log"
