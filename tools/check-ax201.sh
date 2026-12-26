#!/bin/bash
# G8 v1.2 read-only. No Bluetooth addresses, keys or serials are printed.
set -eu
loaded=$(/usr/sbin/kextstat 2>/dev/null)
result=0
check_build() {
    if printf '%s\n' "$loaded" | grep -F "$1 (" | grep -Fqi "$2"; then
        echo "Matched $1"
    else
        echo "Check loaded build of $1"
        result=1
    fi
}
check_build com.zxystd.IntelBluetoothFirmware A9BD2771-F167-35BE-9F7D-6804816768F4
check_build com.retropineaple.BTLEAdvFixup E6F27975-FBE2-3FBD-A97E-8199AD7BABB9
check_build as.acidanthera.BlueToolFixup 037F9890-9A93-3E7F-AC9B-4AD018E0A67B
args=" $(/usr/sbin/sysctl -n kern.bootargs) "
for flag in -btleadv -btlfxallowanyaddr -btleadvnodupfilter -btleadvlocalkeys -btleadvirklist -btleadvswirk; do
    if [[ $args != *" $flag "* ]]; then
        echo "Missing $flag"
        result=1
    fi
done
fw=$(/usr/sbin/ioreg -r -n IntelBluetoothFirmware -l -w0 -d1)
printf '%s\n' "$fw" | grep -E '"fw_(name|version)" =' || true
if [[ $fw != *'ibt-19-0-4.sfi'* || $fw != *'build 83 week 7 2026'* ]]; then
    echo 'Firmware differs from the tested AX201 or is unavailable.'
    result=1
fi
/usr/sbin/ioreg -l -w0 -d1 | grep -E '"BTLEAdv(OwnPhyEvents|OwnLengthEvents|LengthRewrites|SwIrkEnabled|EventPipes)" =' || true
echo 'This checks the running build. Test connection and wake separately.'
exit "$result"
