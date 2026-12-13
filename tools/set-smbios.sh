#!/bin/bash
# set-smbios.sh - fill in YOUR OWN SMBIOS identity before first boot (the published config ships blank).
# Usage (macOS):  bash set-smbios.sh /path/to/EFI/OC/config.plist /path/to/OpenCore-1.0.8/Utilities/macserial/macserial
# Generates a MacBookPro16,2 serial + MLB with macserial, a fresh SystemUUID, and sets ROM to this
# Mac's en0 MAC address. Never reuse someone else's values (or ones from a guide): iServices will break.
set -euo pipefail
CFG="${1:?config.plist path}"; MS="${2:?path to macserial}"
PB=/usr/libexec/PlistBuddy
read -r SERIAL MLB < <("$MS" --model MacBookPro16,2 --num 1 | tr -d '|' | awk '{print $1, $2}')
UUID=$(uuidgen)
MAC=$(ifconfig en0 2>/dev/null | awk '/ether/{print $2}' | tr -d ':')
[ -n "$MAC" ] || { echo "en0 has no MAC; set PlatformInfo>Generic>ROM by hand"; MAC=000000000000; }
cp "$CFG" "$CFG.bak-before-smbios"
$PB -c "Set :PlatformInfo:Generic:SystemSerialNumber $SERIAL" "$CFG"
$PB -c "Set :PlatformInfo:Generic:MLB $MLB" "$CFG"
$PB -c "Set :PlatformInfo:Generic:SystemUUID $UUID" "$CFG"
python3 - "$CFG" "$MAC" <<'PY'
import plistlib,sys
p=plistlib.load(open(sys.argv[1],'rb')); p['PlatformInfo']['Generic']['ROM']=bytes.fromhex(sys.argv[2])
plistlib.dump(p,open(sys.argv[1],'wb'))
PY
plutil -lint "$CFG"
echo "Set serial $SERIAL (check it is NOT valid at checkcoverage.apple.com), MLB, UUID and ROM. Backup: $CFG.bak-before-smbios"
