#!/bin/bash
# g8-diag-dump.sh - one-command diagnostic dump for the HP EliteBook x360 1040 G8 OpenCore build.
# Run in macOS:   bash g8-diag-dump.sh            (no sudo needed)
#                 bash g8-diag-dump.sh --hours 6  (how far back to read the system log, default 2)
# Output: ~/Desktop/g8-diag-<date>.zip. Attach it to a GitHub issue.
# It removes serial numbers, MLB, ROM, every UUID, MAC addresses, your user name, full name and computer name,
# and /Users/<name> paths (best effort: pattern-based). Open the zip and check it before posting it publicly.
set -u
HOURS=2; [ "${1:-}" = "--hours" ] && HOURS="${2:-2}"
TS=$(date +%Y%m%d-%H%M%S); OUT="$HOME/Desktop/g8-diag-$TS"; mkdir -p "$OUT"
KEXTS="WhateverXe|TabletSwitch|ChatoTunes|MusicSoftKE|ForbiddenItlwm|AppleALC|LatSOF|VoodooI2C|VoodooPS2|ECEnabler|RTCMemoryFixup|HibernationFixup|BlueToolFixup|BTLEAdvFixup|IntelBluetooth|Lilu|VirtualSMC|SMCBattery|SMCProcessor|USBToolBox|NVMeFix|AMFIPass|SimpleHDA"
# Identifiers of this Mac and user, removed from everything the dump writes.
ME_USER="$(id -un)"; ME_FULL="$(id -F 2>/dev/null)"; ME_HOST="$(scutil --get LocalHostName 2>/dev/null)"
ME_COMP="$(scutil --get ComputerName 2>/dev/null)"; ME_SHORT="$(hostname -s 2>/dev/null)"
esc() { printf '%s' "$1" | sed -e 's/[][\\/.*^$|+?(){}]/\\&/g'; }
redact() {
  local args=() v
  for v in "$ME_FULL" "$ME_COMP" "$ME_HOST" "$ME_SHORT" "$ME_USER"; do
    [ ${#v} -ge 3 ] && args+=(-e "s/$(esc "$v")/<redacted>/gI")
  done
  sed -E \
  -e 's/("?(IOPlatformSerialNumber|IOPlatformUUID|serial-number|board-id-serial|SystemSerialNumber|MLB|ROM|SystemUUID|platform-uuid|IOMACAddress|BSD Name MAC)"? *[=:] *)[^,;}]*/\1<redacted>/g' \
  -e 's/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/<uuid>/g' \
  -e 's/([0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}/<mac>/g' \
  -e "s#/Users/[^/ ]+#/Users/<user>#g" \
  ${args[@]+"${args[@]}"} ; }
# File names of crash reports contain the computer name: strip it.
safename() { local n="$1" v; for v in "$ME_COMP" "$ME_HOST" "$ME_SHORT" "$ME_USER"; do [ ${#v} -ge 3 ] && n="${n//$v/redacted}"; done; printf '%s' "$n"; }
run() { local f="$1"; shift; { echo "\$ $*"; "$@" 2>&1; } | redact > "$OUT/$f"; }

echo "Collecting into $OUT ..."
run 00-system.txt sh -c 'sw_vers; uname -a; sysctl -n hw.model machdep.cpu.brand_string kern.osversion; sysctl kern.boottime kern.hibernatecount 2>/dev/null; uptime; date'
run 01-bootargs.txt sh -c 'sysctl -n kern.bootargs; nvram boot-args 2>/dev/null; nvram 4D1FDA02-38C7-4A6A-9CC6-4BCCA8B30102:opencore-version 2>/dev/null; csrutil status'
run 02-kexts-loaded.txt sh -c "kmutil showloaded --list-only 2>/dev/null | grep -Ei '$KEXTS' || kextstat | grep -Ei '$KEXTS'"
# Driver state published in the I/O Registry by the custom kexts
run 10-ioreg-whateverxe.txt sh -c "ioreg -l -w0 | grep -E 'WEX|TGLStampFix|ScanlineKick|HangSnaps|CSB|WhateverXe' | grep -v -i serial"
run 11-ioreg-tabletswitch.txt sh -c "ioreg -l -w0 -r -c TabletSwitch"
run 12-ioreg-audio.txt sh -c "ioreg -l -w0 | grep -E 'layout-id|alc-layout-id|AppleALC|LatSOF' | head -80"
run 13-ioreg-wifi-bt.txt sh -c "ioreg -l -w0 -r -c ForbiddenItlwm 2>/dev/null | grep -Ev 'MAC|Address' | head -200"
run 14-ioreg-battery.txt sh -c "ioreg -l -w0 -r -c AppleSmartBattery | grep -Ev 'Serial' | head -120"
run 15-ioreg-input.txt sh -c "ioreg -w0 -r -c VoodooI2CDeviceNub 2>/dev/null | head -100; ioreg -w0 -r -c ApplePS2Controller 2>/dev/null | head -60"
# Kernel log for the custom/critical kexts
run 20-log-kexts.txt log show --last "${HOURS}h" --style compact --predicate "sender CONTAINS[c] 'WhateverXe' OR sender CONTAINS[c] 'TabletSwitch' OR sender CONTAINS[c] 'ChatoTunes' OR sender CONTAINS[c] 'MusicSoftKE' OR sender CONTAINS[c] 'ForbiddenItlwm' OR sender CONTAINS[c] 'AppleALC' OR sender CONTAINS[c] 'LatSOF' OR eventMessage CONTAINS 'WEX' OR eventMessage CONTAINS 'TabletSwitch'"
run 21-log-gpu.txt log show --last "${HOURS}h" --style compact --predicate "eventMessage CONTAINS[c] 'gpuRestart' OR eventMessage CONTAINS[c] 'IGAccel' OR eventMessage CONTAINS[c] 'GPU Restart' OR eventMessage CONTAINS[c] 'watchdog'"
run 22-log-sleep.txt sh -c "pmset -g; pmset -g log | tail -400"
run 23-dmesg.txt sh -c "dmesg 2>/dev/null || echo 'dmesg needs sudo; skipped'"
# Panic and GPU reset reports from the last 7 days (copied, not moved)
mkdir -p "$OUT/reports"
for d in /Library/Logs/DiagnosticReports "$HOME/Library/Logs/DiagnosticReports"; do
  [ -d "$d" ] || continue
  find "$d" -maxdepth 2 -type f \( -name '*.panic' -o -name '*.gpuRestart' -o -name '*.shutdownStall' -o -name 'WindowServer*.ips' -o -name 'Kernel*' \) -mtime -7 2>/dev/null | while read -r f; do
    redact < "$f" > "$OUT/reports/$(safename "$(basename "$f")")" 2>/dev/null
  done
done
ls -la "$OUT/reports" 2>&1 | redact > "$OUT/reports/_index.txt"
( cd "$(dirname "$OUT")" && zip -qr "$OUT.zip" "$(basename "$OUT")" ) && rm -rf "$OUT"
echo "Done: $OUT.zip"
