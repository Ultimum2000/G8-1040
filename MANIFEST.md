# G8 v1.3 testing manifest

v1.3 is v1.2 with MusicSoftKE replaced by ChatoTunes 0.1.1 and its config entry renamed.

The public v1.1 EFI supplies the sanitized config, ACPI, Wi-Fi and v61.22 graphics build. Both variants use stock OpenCore 1.0.8. The other changes inside each EFI folder, carried over from v1.2, are the AX201 loader executable, BTLEAdvFixup executable and Info.plist, and three additional Bluetooth boot arguments. Firmware notices are outside the EFI folder.

[Bluetooth build details](custom/AX201/README.md) · [SHA-256 checksums](SHA256SUMS.txt)

## Kexts in EFI (both variants identical)

| Kext | Version | Binary sha256 |
|---|---|---|
| AMFIPass.kext | 1.4.1 | `2d36aeca1740` |
| AppleALC.kext | 1.9.8 | `d94e4bcd3981` |
| BTLEAdvFixup.kext | 0.9.13 G8 pairfix2 | `cfd8994dda52` |
| BlueToolFixup.kext | 2.7.2 | `1478e133536d` |
| ChatoTunes.kext | 0.1.1 | `b69897963a8d` |
| ECEnabler.kext | 1.0.2 | `4a8cbbe0f8c9` |
| ForbiddenItlwm.kext | 0.7.0 | `12a506756aba` |
| HibernationFixup.kext | 1.5.4 | `b188829df4a2` |
| IntelBluetoothFirmware.kext | 2.4.0 G8 | `74d8a55a975b` |
| Lilu.kext | 1.7.2 | `ff98508b40a1` |
| NVMeFix.kext | 1.1.3 | `3e2632eaf09c` |
| RTCMemoryFixup.kext | 1.0.7 | `1ced8729a787` |
| SMCBatteryManager.kext | 1.3.8 | `2f0b3525cd85` |
| SMCProcessor.kext | 1.3.8 | `87b0c5497af7` |
| SimpleHDA.kext | 1.0.2 | `78914c0dc1c8` |
| TabletSwitch.kext | 0.1.0 | `d0f51dd3460c` |
| USBToolBox.kext |  | `c5c8dc205a07` |
| UTBMap.kext | 1.1 | (codeless) |
| VirtualSMC.kext | 1.3.8 | `b55cd581b012` |
| VoodooI2C.kext | 2.9.1 | `d3362d39e5ff` |
| VoodooI2CHID.kext | 1.0 | `6eeb108e59ca` |
| VoodooPS2Controller.kext | 2.3.7 | `f78d6bf95fb4` |
| WhateverXe.kext | 0.8.6 | `105f1e522c25` |

## Custom components

The custom ZIP contains binaries. Source is in this repository. Debug builds log more; some need a boot-arg for the full log.

| Component | release | debug | Debug boot-arg | Source |
|---|---|---|---|---|
| AX201 Bluetooth | Both drivers as shipped | Same release binaries in both EFIs | See README | [Source, firmware and patches](custom/AX201/README.md) |
| WhateverXe fork 0.8.6 | `105f1e52` (both EFIs) | `13b29d3b` (separate, no dSYM) | `-wexdbg` | [v1.0 bundle plus v1.1 patch](custom/WhateverXe-fork/source/README.md) |
| TabletSwitch 0.1.0 + SSDT-TBSW | `d0f51dd3` (rebuild = shipped) | `09e92c0e` (logs notifies + TMOD reads) | none | cpp, build.sh, debug patch, SSDT-TBSW.dsl |
| ChatoTunes 0.1.1 (was MusicSoftKE) | `b6989796` (both EFIs) | `301e0e0f` | `-chatotunesdbg` | cpp, build.sh |
| ForbiddenItlwm 0.7.0-alpha.2 + RF-kill | `12a50675` (rebuild = shipped) | `5cf7aa9d` | `-itllog` | RF-kill patches (upstream PRs #144/#146) + debug patch |
| LatSOFAudio 1.0.1 (4-ch mic, /Library/Extensions) | `785f83f6` (rebuild = shipped) | `f63c8979` | none | patch + full source tarball (tarball still says 1.0.0) |
| AppleALC 1.9.8 layout 41 | from the live ESP | upstream DEBUG once PR #988 merges | | patch |
| SSDTs | .aml in EFI | n/a | | only EC1213, ODVP, TBSW have .dsl so far |
| tools/g8-diag-dump.sh | one-command log/diagnostic dump | | | |

## Public configuration
- PlatformInfo serial, MLB, SystemUUID, ROM blanked (run tools/set-smbios.sh).
- Misc > Entries is empty. Add your own OS paths if needed.
- CodecCommander, AX201ProductName and OpenCanopy remain excluded.
- Custom picker removed (ships the stock OpenCore picker): no OpenPanels.efi, OpenNtfsDxe.efi or Resources/Panels; PickerMode Builtin, Timeout 10, AllowSetDefault true (Ctrl+Enter sets the default).
- ChatoTunes 0.1.1 is MusicSoftKE 0.1.0 under a new name: kext name, bundle ID (`org.g8hackintosh.ChatoTunes`), boot-args and log text. The old boot-args still work. [How to update](README.md#updating-from-musicsoftke).
- Our SSDTs (BATT, CC285, PNLF) use OEM ID `G8X`.
- RELEASE omits `-wex-l3restore` and the following diagnostics from DEBUG: `-v keepsyms=1 debug=0x100 msgbuf=1048576 -wex-recorder` and the `-itlawdl*` switches; Misc>Debug AppleDebug off, Target 3.

## Testing
- Both v1.3 configs passed OpenCore 1.0.8 validation. Six BTLEAdvFixup C++ tests and six Python checks passed. Two M720 reconnects succeeded on the development G8. Neither packaged v1.3 EFI has been boot-tested.
- ChatoTunes `b6989796` booted on the development G8 and Apple Music streams played.
