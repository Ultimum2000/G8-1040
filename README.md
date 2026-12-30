# OpenCore EFI for the HP EliteBook x360 1040 G8 (macOS Tahoe 26.7.2)

**[Download v1.3 for testing](https://github.com/Ultimum2000/G8-1040/releases/tag/v1.3)** · [Previous stable release v1.1](https://github.com/Ultimum2000/G8-1040/releases/tag/v1.1) · [Checksums](SHA256SUMS.txt)

Choose `G8-EFI-RELEASE-v1.3.zip` for normal boot or `G8-EFI-DEBUG-v1.3.zip` for troubleshooting. Individual drivers are in `G8-custom-kexts-v1.3.zip`. The repository holds the setup tools and source.

OpenCore 1.0.8 EFI and the custom drivers made for this laptop: HP EliteBook x360 1040 G8,
Intel i7-1185G7 (Tiger Lake, Iris Xe), 32 GB, 14" touch panel, Intel AX201 Wi-Fi/BT.
SMBIOS MacBookPro16,2. Tested only on **macOS 26.7.2 (25G332)**: the Wi-Fi driver supports 26.7.1–26.7.3, so don't update macOS.

**Iris Xe acceleration is experimental.** It relies on WhateverXe (b00t0x) plus our fork with fixes for this machine.
Expect occasional GPU resets. See *Known issues*.

## What changed in v1.3

`MusicSoftKE`, the driver that makes Apple Music streams play, is now called `ChatoTunes`. It works the same way. On the development G8 it loaded and a streamed song played. If you keep your own EFI, see [Updating from MusicSoftKE](#updating-from-musicsoftke). Everything else in both EFIs is unchanged from v1.2.

The packaged v1.3 EFIs have only been checked offline and still need a USB boot test, so keep a bootable backup.

## Bluetooth carried forward from v1.2

The Intel AX201 update includes newer Bluetooth firmware, fixes the loader’s version reporting and enables two controller events used during Bluetooth LE setup. Both EFIs include the matching pairing patch and boot arguments.

A Logitech M720 reconnected on the first attempt after two power cycles in 1.5 and 1.3 seconds. A phone link also reached ready state. Both Bluetooth components changed together. **Longer testing is pending**, including idle, hibernate, discovery and Continuity. The development G8 used a different Wi-Fi build.

Keep both Bluetooth kexts and the new config together. After boot, run `bash tools/check-ax201.sh` from this repository. See [Bluetooth builds and testing](custom/AX201/README.md).

## Graphics carried forward from v1.1

Both EFIs use the WhateverXe release binary tested on the G8 with config v61.22. The Metal compute workaround targets hangs seen while scrolling PDFs in Preview and during background media analysis. Those tests ran without resets on the follow-up runs. A separate WindowServer hang still occurred with clock scaling active.

GPU clock scaling and media power gating are enabled. On AC, one HEVC playback test held 60 fps while reported GPU power fell from about 2.1 W to 0.8 W with scaling. Short compute jobs ran more slowly. These measurements do not establish a battery-life gain.

The stock OpenCore picker and Wi-Fi driver remain unchanged from v1.1. The experimental video encoder and graphics recorder trials are outside this release.

## Two EFIs

| Folder | Use it for |
|---|---|
| `EFI-RELEASE/` (G8-EFI-RELEASE zip) | Daily use: OpenCore RELEASE, quiet boot, no recorder overhead. |
| `EFI-DEBUG/` (G8-EFI-DEBUG zip) | Reporting problems: OpenCore DEBUG (writes `opencore-*.txt` logs to the ESP), verbose boot, `keepsyms=1 debug=0x100`, a big `msgbuf`, and the WhateverXe hang recorder (`-wex-recorder`). |

Both use the same kexts and ACPI. Only the OpenCore binaries, `Misc > Debug` and the boot-args differ.

## Install

1. Keep a bootable backup. Copy the `EFI` folder from one ZIP to the root of a FAT32 USB drive. Start with RELEASE.
2. **Set your own SMBIOS before booting.** When upgrading, transfer only your own `SystemSerialNumber`, `MLB`, `SystemUUID` and `ROM` into the new config under `PlatformInfo > Generic`. Keep the new boot arguments. For a first install, use the script below with paths adjusted to your USB and OpenCore 1.0.8 macserial. It reads the current Mac's en0 address, so verify the ROM belongs to the target laptop.

   ```sh
   bash tools/set-smbios.sh /Volumes/USB/EFI/OC/config.plist /path/to/Utilities/macserial/macserial
   ```

3. Check the BIOS settings below. Boot the USB using F9 and verify graphics, networking and wake before replacing the internal EFI. If you have trouble, boot your backup or return to [v1.1](https://github.com/Ultimum2000/G8-1040/releases/tag/v1.1).
4. Dual boot: don't pick another OS while Windows is hibernated (shut Windows down fully first). To add a Linux entry to the picker, add a `Misc > Entries` item with your own disk's device path.
   Windows is found automatically.
5. Copy the EFI to the ESP **from Linux or Windows if you can**. macOS's FAT driver once produced duplicate 8.3 names on this ESP,
   and Linux's fsck then renamed the kext folders. If you copy from macOS, check afterwards with `fsck_msdos -n`.
6. After signing in to macOS, [turn off Force Click](#after-installing-macos) and test the physical trackpad button. This applies to both RELEASE and DEBUG.

### Updating from MusicSoftKE

`ChatoTunes` is the new name of `MusicSoftKE`. It does the same thing. If you replace your whole `EFI` folder with a release ZIP that has ChatoTunes, there is nothing extra to do. If you keep your own EFI:

1. Back up your EFI. Copy `ChatoTunes.kext` (from `custom/ChatoTunes/release` in the custom kexts ZIP) to `EFI/OC/Kexts`.
2. In `config.plist`, change the existing `MusicSoftKE.kext` entry under `Kernel > Add`: set `BundlePath` to `ChatoTunes.kext` and `ExecutablePath` to `Contents/MacOS/ChatoTunes`. Leave it after `Lilu.kext`.
3. Check that no `MusicSoftKE.kext` entry is left, then restart. **Never load both.** They hook the same kernel functions.
4. After the restart, `kmutil showloaded --list-only | grep -i -E 'chatotunes|musicsoftke'` should list only `org.g8hackintosh.ChatoTunes`. You can then delete `MusicSoftKE.kext`.

The boot-args are now `-chatotunesoff` (turn it off) and `-chatotunesdbg` (more logging in the debug build). The old `-musicsoftkeoff` and `-musicsoftkedbg` still work.

## BIOS settings (F10)

Tested on BIOS T93 Ver. 01.25.00. Everything not listed was left at HP's defaults.

| Setting | Value | Why |
|---|---|---|
| Secure Boot | **Disabled** | OpenCore and the kexts aren't signed for HP's Secure Boot keys. |
| Intel VMD (Volume Management Device) | **Disabled** | macOS can't see the NVMe drive behind VMD. |
| Fast Boot | **Off** | The author's setting; leaves time for the F9/F10 menus at power-on. |
| Automatic Keyboard Backlit | **Off** (hopefully temporary) | With it on, the keyboard light fades a few seconds after a cold boot into macOS. Auto mode seems to need the ambient light sensor, which sits on the Intel Sensor Hub and has no macOS driver yet. Turn it back on once the sensor hub works. |
| Keyboard backlight timeout | your choice | Honoured in macOS once Automatic Keyboard Backlit is off ("Never" works). |
| VT-d / Virtualization | can stay on | The config sets `DisableIoMapper`, which the internal mic driver needs. |

## Battery

HP's embedded controller (EC) uses 16-bit fields that macOS's EC driver rejects, so out of the box the battery reads 0 % and HP's EC setup code fails at boot. All of these are in the EFI and work together. Keep them as a set:

| Piece | What it does |
|---|---|
| `SSDT-EC` / `SSDT-EC-USBX` | Fake EC device macOS expects, plus USB power properties |
| `SSDT-BATT` + renames `BTIX→XTIX`, `BTST→XTST` | Battery status and info read byte by byte (8-bit aliases, rewritten `_BST`/`_BIX`) |
| `SSDT-BATFULL` + rename `BAT0._BST→XBST` | Reports the battery as Full instead of "not charging" once it stops charging |
| `ECEnabler.kext` + `-ecebeta` | 16-bit EC reads at runtime. Lilu treats Tahoe as unsupported and switches ECEnabler off without `-ecebeta`. |
| `SSDT-ITLB`, `SSDT-EC1213`, `SSDT-ODVP` + their renames | Let HP's boot-time EC init (`ECRI`, including DPTF/fan setup) finish with byte-safe reads, as on Windows/Linux |
| `SMCBatteryManager.kext` | Shows the battery in macOS |

macOS and Windows report different battery health on the same battery (the author's read ~90 % in macOS, 74.5 % in a Windows battery report). Trust Windows' number.

Tested with the larger of the G8's two battery options. The smaller battery is untested but expected to work: the SSDTs read the same EC fields, and capacity comes from the battery itself.

## Sleep and hibernate

S3 sleep is broken in HP's firmware on this model: it doesn't resume on any OS. Pick one of these.

**Option A: hibernate (what the author uses).** Every sleep writes RAM to disk and powers off. The EFI already has the firmware side
(`HibernateMode=Auto`, `HibernateSkipsPicker=true`, the `ReservedMemory` entry at `0x8B000`, `HibernationFixup` with `-hbfxbeta`,
`-nodisplaysleepDC6 -noDC9 dc6config=0`). Then run once in macOS:

```
sudo pmset -a hibernatemode 25 standby 1
sudo pmset -a powernap 0 tcpkeepalive 0   # optional: fewer scheduled wake-ups
```

`standby 1` matters: with `standby 0` macOS takes the broken S3 path and won't come back.
Each wake is a full power-on (POST plus about 20-45 s), and macOS still wakes itself now and then for maintenance.

**Unresolved real-time clock (RTC) issue.** On the test laptop, the clock stops or runs slowly while the laptop is powered off. This has also happened under Windows. A warm restart also reset the RTC to 2020 once. The cause is still unknown. After a long hibernation, the clock can be behind until macOS syncs over the network. HP sometimes reports an RTC error at startup. The included `RTCMemoryFixup` setting (`rtcfx_exclude=80-AB`) has not resolved the drift. To resync the clock manually, run `sudo sntp -sS time.apple.com` with an internet connection.

**Option B: standard sleep (display off, system stays on).** The screen turns off and the machine stays running (S0, nothing written to disk), which avoids powering off during a break. It uses more battery than hibernate. Real system sleep must be turned off, including on lid close, because macOS's normal sleep goes through the broken S3 path:

```
sudo pmset -a hibernatemode 0 standby 0 sleep 0
sudo pmset -a disablesleep 1      # also stops lid-close sleep
sudo pmset -a displaysleep 10     # minutes until the screen turns off; pick your own
```

To go back to Option A: `sudo pmset -a disablesleep 0 hibernatemode 25 standby 1 sleep 1` (or your own sleep timer).

## HP hotkeys

`SSDT-HOTKEY` (v3.1, in the EFI) remaps HP's special keys to unused key codes so a small helper can act on them:

| Key | Sent as | Action (helper) |
|---|---|---|
| F1 | F17 | Toggle Stage Manager |
| F8 | F16 | Mute/unmute the microphone |
| F12 | F18 | Show Desktop |
| Print Screen | F13 | Screenshot of a selection (Cmd+Shift+4) |
| F11 | F19 (release only) | Airplane mode is handled by the firmware and ForbiddenItlwm's RF-kill fix |
| F2 (Sure View), F9 (keyboard light), brightness, volume | unchanged | Handled by the EC itself or by macOS |

The helper is `hotkey-agent`, a user LaunchAgent (no sudo). Install it with `bash tools/hotkeys/install.sh` (no sudo; see `tools/hotkeys/README.md`), then give it **both**
Accessibility and Input Monitoring in System Settings > Privacy & Security. It's ad-hoc signed, so after any rebuild remove and re-add it in both panes.
Fn Lock switches the row between the HP actions and plain F1-F12.

## After installing macOS

- **Trackpad** — In **System Settings → Trackpad → Point & Click**, turn off **Force Click and haptic feedback** for each macOS account. On our 1040 G8 running Tahoe 26.7.2, some presses felt and sounded like clicks but macOS missed them. Turning this off improved registration in initial testing. Try several light physical clicks and a click-and-drag. You can leave **Tap to click** off. No reboot or EFI changes are needed.
- **Internal mic:** install LatSOFAudio from `custom/LatSOFAudio-4ch/release` in the G8-custom-kexts zip into `/Library/Extensions` (it can't be injected by OpenCore on Tahoe):
  copy it there as root:wheel, `sudo kmutil load -p /Library/Extensions/LatSOFAudio.kext`, allow it in Privacy & Security, reboot.
  It shows up as a second "Internal Microphone". Needs `DisableIoMapper` (already set) and SIP `csr-active-config 0x803` (already set).
- **Accessibility > Display > Reduce transparency: on.** Optional. Moving translucent windows used more GPU power in a later test, while idle readings were similar.
- **Optional fullscreen flicker fix:** if fullscreen games or videos flicker, install `tools/keepcomposite` (`bash tools/keepcomposite/install.sh`). It keeps a tiny, nearly invisible dot on top so fullscreen apps stay composited. Remove it with `uninstall.sh` if you don't see flicker.
- **Don't update macOS.** ForbiddenItlwm supports 26.7.1–26.7.3 only, and BlueToolFixup here carries bluetoothd byte patches for 26.7.2.
  Before any update, review the version-specific patches. Keep the three address resolution flags together and remove them if reverting to v1.1.
- **Don't swap kexts that look outdated:** BlueToolFixup 2.7.2 here is a patched binary (stock 2.7.3 breaks Bluetooth),
  and `AX201ProductName` must stay off (it breaks Bluetooth). Keep the Kernel>Add order Lilu < BlueToolFixup < BTLEAdvFixup.
- **USB map:** `UTBMap.kext` is mapped for this model (1040 G8).
- **Dual boot clock:** macOS keeps the hardware clock in UTC, Windows in local time. Optionally set Windows'
  `HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation\RealTimeIsUniversal` (DWORD 1) so both agree.
- **Ubuntu:** set the fsck pass for `/boot/efi` to 0 in `/etc/fstab`. A boot-time `fsck.fat -a` once renamed OpenCore's kext folders here.
- **Windows hibernate:** the stock picker doesn't know when Windows is hibernated. Shut Windows down fully before booting another OS.

## What works

- Iris Xe with Metal (WhateverXe fork, see `custom/WhateverXe-fork`), internal panel and brightness, sleep via hibernate (S3 is broken on this BIOS)
- Speakers and headphones: AppleALC with ALC285 **layout 41** (`alcid=41`; being upstreamed to AppleALC; the bundled AppleALC already has it)
- Internal mic (4-channel DMIC) via LatSOFAudio, installed separately in /Library/Extensions (see `custom/LatSOFAudio-4ch`)
- Wi-Fi + Bluetooth: ForbiddenItlwm 0.7.0-alpha.2 + RF-kill switch fix (F11 airplane key), [AX201 Bluetooth builds](custom/AX201/README.md) and BlueToolFixup
- Keyboard, trackpad (VoodooPS2 / VoodooI2C, [Force Click off](#after-installing-macos)), touchscreen (Wacom over I2C, works as a pointer and follows rotation)
- HP Fn-row hotkeys (SSDT-HOTKEY + hotkey-agent, see below), battery (see below), NVMe power (NVMeFix)
- Laptop/tablet fold detection (`TabletSwitch`, reports `TabletMode` in ioreg; nothing acts on it yet)
- Apple Music streaming (`ChatoTunes`, Music.app only; called `MusicSoftKE` up to v1.2, see [Updating from MusicSoftKE](#updating-from-musicsoftke))
- Stock OpenCore picker (built-in text picker, 10 s timeout). On first boot it may default to Windows: select macOS and press **Ctrl+Enter** to make it the default (macOS's Startup Disk setting doesn't work for this with OpenCore here).

## Not working / in progress

- Auto-rotation and the rest of the Intel Sensor Hub in this bundle. Fingerprint (FS7606) is a separate project.
- AirDrop is unreliable. S3 sleep doesn't work (the build uses hibernate).

## Known issues

- **Graphics freezes.** WindowServer can still stall for several seconds. Many resets recover on their own. Repeated resets can trigger a watchdog restart. The compute workaround addresses only some workloads. See [WhateverXe #199](https://github.com/b00t0x/WhateverXe/issues/199) and [#331](https://github.com/b00t0x/WhateverXe/issues/331).
- **Performance.** Short jobs may finish more slowly with clock scaling. To compare on a spare USB, change `wexgt=3` to `wexgt=2` to keep media power gating alone. Removing the argument disables both features.
- **Display.** On subsequent test builds we saw brief tearing in the lower third of the panel and one black screen after the HP logo. A second restart restored the panel. We have not established the cause or reproduced these on the public EFIs.
- **Sleep and timekeeping.** S3 sleep is broken on the test BIOS. One overnight hibernate wake stalled before any OpenCore log appeared. The RTC can drift while powered off and has also reset to 2020 during a warm restart. The cause remains unknown. See [Sleep and hibernate](#sleep-and-hibernate).
- **Bluetooth and Continuity.** Earlier builds sometimes lost discovery or failed to reconnect the M720. The first v1.2 reconnect tests passed. Discovery after extended use, AirDrop and Universal Clipboard still need testing.
- **Other limits.** Automatic tablet rotation and fingerprint support are outside this EFI. The 54 Wh battery remains untested.

For a report, include the EFI variant, OS build, power source and what was happening when the problem appeared. Review any [diagnostics](#reporting-a-problem) before posting.

## Boot-args

| Arg | Why |
|---|---|
| `-disablegfxfirmware` | Host scheduling without GuC (required for WhateverXe on TGL) |
| `-allow3d -igfxdvmt` | WhateverXe: allow Metal; DVMT fix |
| `-wex-noccs` | Disable the compute command streamer. Some compute hangs still occurred with this alone. |
| `-wex-tgl-stampfix` | Experimental stuck-stamp recovery (WhateverXe #109) |
| `-wex-scanlinekick` | Experimental scheduler retry. Its effectiveness remains unconfirmed. |
| `-wex-tgl-no-posh` | Suppress POSH requests on supported Tiger Lake render restores |
| `-wex-mtl-compute-fix` | Apply the compute workaround in memory for the matching Metal driver build |
| `wexgt=3` | Dynamic GPU frequency and media power gating |
| `-wex-l3restore` | DEBUG only. Uses the recorder’s startup snapshot to restore L3 settings around render resets. |
| `-nopsr` | Panel self-refresh off; fewer GPU resets |
| `-nodisplaysleepDC6 -noDC9 dc6config=0` | Display-wake watchdog fix (WhateverXe #63) |
| `alcid=41` | Audio layout 41 |
| `-chatotunesoff` | Not set by default. Turns ChatoTunes off. |
| `-hbfxbeta` | HibernationFixup on Tahoe |
| `-ecebeta` | ECEnabler on Tahoe |
| `-btleadv -btlfxallowanyaddr -btleadvnodupfilter` | BTLEAdvFixup / BlueToolFixup |
| `-btleadvlocalkeys -btleadvirklist -btleadvswirk` | Software address resolution in the included BTLEAdvFixup build. Use all three together. |
| `rtcfx_exclude=80-AB` | RTCMemoryFixup range for the HP RTC error |
| `itlawdlintcoal=4 itlawdltxqueue=4096` | ForbiddenItlwm AWDL tuning |
| DEBUG only: `-v keepsyms=1 debug=0x100 msgbuf=1048576 -wex-recorder` and the `-itlawdl*` switches (driver defaults, listed explicitly in the tested config) | Logging |

## Reporting a problem

Boot `EFI-DEBUG`, reproduce, then run `bash tools/g8-diag-dump.sh` (no sudo). It writes `~/Desktop/g8-diag-<date>.zip`
with boot-args, loaded kexts, driver state, the relevant kernel log, and the panic/GPU-reset reports of the last 7 days.
The script attempts to redact identifiers. Inspect the ZIP and logs for personal information before sharing. Also attach `EFI/opencore-*.txt` from the ESP if boot itself fails.

## AI-assisted development

I built this setup with help from Anthropic’s Claude and OpenAI’s Codex. I used both for driver development, debugging, ACPI patches, and documentation. I tested the setup on my own EliteBook x360 1040 G8. Some features are still experimental, and I welcome test results from other G8 owners.

## Credits

acidanthera (OpenCore, Lilu, AppleALC, VirtualSMC, HibernationFixup, RTCMemoryFixup, NVMeFix, AMFIPass),
b00t0x (WhateverXe), ForbiddenItlwm authors, mor3a (software address resolution), OpenIntelWireless (IntelBluetoothFirmware), VoodooI2C and VoodooPS2 teams,
1Revenger1 (ECEnabler), USBToolBox, macintelk (LatSOFAudio), SaqibAlMalik (stampfix), rodgod-rr, gupaixao and moliyu (Metal compute work), and everyone on WhateverXe #199.
