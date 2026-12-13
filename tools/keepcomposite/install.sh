#!/bin/bash
# Installs keepcomposite for the current user as a LaunchAgent. No sudo.
# Run from this folder:  bash install.sh
set -euo pipefail
cd "$(dirname "$0")"
LABEL=org.g8hackintosh.keepcomposite
BIN_DIR="$HOME/Library/G8Tools"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
[ -x ./keepcomposite ] || { echo "No ./keepcomposite binary here. Run: bash build.sh"; exit 1; }

mkdir -p "$BIN_DIR" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
cp ./keepcomposite "$BIN_DIR/keepcomposite"
chmod 755 "$BIN_DIR/keepcomposite"

cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$LABEL</string>
	<key>ProgramArguments</key>
	<array>
		<string>$BIN_DIR/keepcomposite</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
	<key>ThrottleInterval</key>
	<integer>10</integer>
	<key>LimitLoadToSessionType</key>
	<string>Aqua</string>
	<key>ProcessType</key>
	<string>Interactive</string>
	<key>StandardErrorPath</key>
	<string>$HOME/Library/Logs/keepcomposite-stderr.log</string>
</dict>
</plist>
PLIST
plutil -lint "$PLIST" >/dev/null
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Installed $BIN_DIR/keepcomposite and started $LABEL."
echo "No permissions needed. It draws a 2x2 pt, nearly transparent dot in the bottom-right corner of each screen."
