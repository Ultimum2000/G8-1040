# AX201 Bluetooth builds for G8 v1.2

These builds target the internal Intel AX201 (USB 8087:0026) on the EliteBook x360 1040 G8 running Tahoe 26.7.2 (25G332). Use the two kexts and the matching OpenCore configuration together. Both EFI variants include the same Bluetooth binaries. The custom ZIP also provides them under `custom/AX201/release`.

## What changed

- **IntelBluetoothFirmware 2.4.0, G8 build.** The loader includes the Intel `ibt-19-0-4.sfi` and `.ddc` pair from [linux-firmware](https://gitlab.com/kernel-firmware/linux-firmware/-/tree/main/intel). The test machine reports build 83, week 7 of 2026. The loader reports the firmware name and version, handles a different firmware version left running by a previous boot and limits reset attempts. A failed transfer now reports failure. A blank firmware name with the previous loader could be a reporting bug.
- **BTLEAdvFixup 0.9.13, G8 pairfix2.** Based on [ForbiddenItlwm PR 178](https://github.com/retropineaple/ForbiddenItlwm/pull/178), this build enables the controller's PHY update and data length events. It sends the fallback remote feature reads one at a time. We observed both native events and fallback rewrites. Duplicate events remain possible.
- **Configuration.** Keep the existing BlueToolFixup build and add `-btleadvlocalkeys -btleadvirklist -btleadvswirk` together. These flags enable the software address resolution trial. Avoid mixing these flags with the v1.1 binaries. The bundle includes no automatic Bluetooth restarts or background monitoring.

## Verification

Run `bash tools/check-ax201.sh` from the repository root. The script checks loaded UUIDs and flags, then prints the reported firmware and available event counters. Counters may be absent until a connection occurs.

| Component | Mach-O UUID |
|---|---|
| IntelBluetoothFirmware | `A9BD2771-F167-35BE-9F7D-6804816768F4` |
| BTLEAdvFixup | `E6F27975-FBE2-3FBD-A97E-8199AD7BABB9` |

The development machine ran both builds together with a different Wi-Fi build. The public loader has its local debug paths removed with `strip -S`. We verified matching executable code, firmware payloads, UUID and normal symbols. The packaged USB boot and long-term behavior still need testing.

Pair the mouse once. Power it off and on without holding the channel button. Check that it reconnects to the same entry, then repeat after idle and hibernation. Also test discovery, Bluetooth audio and both directions of Universal Clipboard. Report the OS build, controller model, elapsed times and whether the problem follows sleep. Remove identifying details from logs.

To roll back, boot a known-good backup or use the [complete v1.1 EFI](https://github.com/Ultimum2000/G8-1040/releases/tag/v1.1) with your own SMBIOS. Shut down fully before comparing firmware versions.

## Source and build notes

The source archives include the changes. The separate patches show the differences for review. Extract each archive into a clean directory.

- [Loader source](source/IntelBluetoothFirmware-G8.tar.gz) and [code changes](source/loader.patch) against [OpenIntelWireless v2.4.0](https://github.com/OpenIntelWireless/IntelBluetoothFirmware/tree/b9127f5e1ede477577470cc4d4f55134a2901f5b). The two replacement firmware files are in the archive under `IntelBluetoothFirmware/fw`. The text patch covers code only.
- [Pairing source and tests](source/BTLEAdvFixup-G8.tar.gz) and [changes](source/pairfix2.patch) against [fa353457](https://github.com/retropineaple/ForbiddenItlwm/tree/fa353457129ff37793c117863152241cddc5914a). Use the Tahoe target.

For the loader, place [MacKernelSDK](https://github.com/acidanthera/MacKernelSDK/tree/3f750085caa17ec3a7880f11c11bf4f48cd6a164) beside the Xcode project as `MacKernelSDK`. Build the IntelBluetoothFirmware target for x86_64 with Xcode and Python 3. From the extracted loader directory run

```sh
xcodebuild -project IntelBluetoothFirmware.xcodeproj -target IntelBluetoothFirmware -configuration Release ARCHS=x86_64 CODE_SIGNING_ALLOWED=NO
```

For BTLEAdvFixup, set `DEPS` to an absolute directory containing MacKernelSDK and a DEBUG Lilu.kext with SDK headers. From the extracted pairing directory run

```sh
python3 tools/build_btleadv.py --target tahoe --tree "$DEPS" --out "$PWD/out"
```

The modified driver sources retain the upstream [GPLv3 license](LICENSE). Intel firmware is distributed in binary form under the [Intel Bluetooth notice](LICENCE.ibt_firmware) and the loader project's [firmware notice](iwlwifi-firmware-license). See the root [manifest](../../MANIFEST.md) and [checksums](../../SHA256SUMS.txt).
