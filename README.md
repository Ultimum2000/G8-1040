# OpenCore EFI for the HP EliteBook x360 1040 G8 (macOS Tahoe 26.7.2)

> **Download:** the EFI folders are on the [Releases](https://github.com/Ultimum2000/G8-1040/releases) page: `G8-EFI-RELEASE-v1.0.zip`, `G8-EFI-DEBUG-v1.0.zip`, and `G8-custom-kexts-v1.0.zip` (release and debug builds of every custom kext). This repo holds the docs, tools and source.
>
> Built from the author's daily-driver config (v61.14).

OpenCore 1.0.8 EFI and the custom drivers made for this laptop: HP EliteBook x360 1040 G8,
Intel i7-1185G7 (Tiger Lake, Iris Xe), 32 GB, 14" touch panel, Intel AX201 Wi-Fi/BT.
SMBIOS MacBookPro16,2. Tested only on **macOS 26.7.2 (25G332)**: the Wi-Fi driver supports 26.7.1–26.7.3, so don't update macOS.

**Iris Xe acceleration is experimental.** It relies on WhateverXe (b00t0x) plus our fork with fixes for this machine.
Expect occasional GPU resets. See *Known issues*.

## Two EFIs

| Folder | Use it for |
|---|---|
| `EFI-RELEASE/` (G8-EFI-RELEASE zip) | Daily use: OpenCore RELEASE, quiet boot, no recorder overhead. |
| `EFI-DEBUG/` (G8-EFI-DEBUG zip) | Reporting problems: OpenCore DEBUG (writes `opencore-*.txt` logs to the ESP), verbose boot, `keepsyms=1 debug=0x100`, a big `msgbuf`, and the WhateverXe hang recorder (`-wex-recorder`). |

Both use the same kexts and ACPI. Only the OpenCore binaries, `Misc > Debug` and the boot-args differ.

## Install

1. Try it from a USB stick first: copy one `EFI` folder to a FAT32 USB and boot it with F9.
2. **Set your own SMBIOS.** The config ships with a blank serial, MLB, UUID and ROM. Run
   `bash tools/set-smbios.sh EFI/OC/config.plist <OpenCore-1.0.8>/Utilities/macserial/macserial`.
3. Set the BIOS options below.
4. Dual boot: don't pick another OS while Windows is hibernated (shut Windows down fully first). To add a Linux entry to the picker, add a `Misc > Entries` item with your own disk's device path.
   Windows is found automatically.
5. Copy the EFI to the ESP **from Linux or Windows if you can**. macOS's FAT driver once produced duplicate 8.3 names on this ESP,
   and Linux's fsck then renamed the kext folders. If you copy from macOS, check afterwards with `fsck_msdos -n`.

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

**Known unsolved issue (RTC):** on the author's unit the real-time clock stops or crawls whenever the laptop is fully powered off, under Windows too, so it's a hardware fault in the board's clock power path. After a long hibernate the clock is behind until macOS syncs over the network, and sometimes HP's POST shows an RTC error. Your unit may not have this. `RTCMemoryFixup` with `rtcfx_exclude=80-AB` is included and harmless, but it doesn't fix this. To correct the clock right away: `sudo sntp -sS time.apple.com`.

**Option B: standard sleep (display off, system stays on).** The screen turns off and the machine stays running (S0, nothing written to disk), so waking is instant and the RTC problem never comes up. It uses more battery than hibernate. Real system sleep must be turned off, including on lid close, because macOS's normal sleep goes through the broken S3 path:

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

- **Internal mic:** install LatSOFAudio from `custom/LatSOFAudio-4ch/release` in the G8-custom-kexts zip into `/Library/Extensions` (it can't be injected by OpenCore on Tahoe):
  copy it there as root:wheel, `sudo kmutil load -p /Library/Extensions/LatSOFAudio.kext`, allow it in Privacy & Security, reboot.
  It shows up as a second "Internal Microphone". Needs `DisableIoMapper` (already set) and SIP `csr-active-config 0x803` (already set).
- **Accessibility > Display > Reduce transparency: on.** It cut idle WindowServer load from ~25 % to under 1 % on this machine.
- **Optional fullscreen flicker fix:** if fullscreen games or videos flicker, install `tools/keepcomposite` (`bash tools/keepcomposite/install.sh`). It keeps a tiny, nearly invisible dot on top so fullscreen apps stay composited. Remove it with `uninstall.sh` if you don't see flicker.
- **Don't update macOS.** ForbiddenItlwm supports 26.7.1–26.7.3 only, and BlueToolFixup here carries bluetoothd byte patches for 26.7.2.
  Before any update, boot once without `-btleadv -btleadvnodupfilter`.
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
- Wi-Fi + Bluetooth: ForbiddenItlwm 0.7.0-alpha.2 + RF-kill switch fix (F11 airplane key), IntelBluetoothFirmware, BlueToolFixup, BTLEAdvFixup
- Keyboard, trackpad (VoodooPS2 / VoodooI2C), touchscreen (Wacom over I2C, works as a pointer and follows rotation)
- HP Fn-row hotkeys (SSDT-HOTKEY + hotkey-agent, see below), battery (see below), NVMe power (NVMeFix)
- Laptop/tablet fold detection (`TabletSwitch`, reports `TabletMode` in ioreg; nothing acts on it yet)
- Apple Music streaming (`MusicSoftKE`, Music.app only)
- Stock OpenCore picker (built-in text picker, 10 s timeout). On first boot it may default to Windows: select macOS and press **Ctrl+Enter** to make it the default (macOS's Startup Disk setting doesn't work for this with OpenCore here).

## Not working / in progress

- Auto-rotation and the rest of the Intel Sensor Hub (no macOS driver yet). Fingerprint (FS7606) is a separate project.
- AirDrop is unreliable. S3 sleep doesn't work (the build uses hibernate).

## Known issues

- **GPU resets:** a few per hour under some workloads, usually self-recovering. Occasional reset loops end in a WindowServer watchdog. `-nopsr` lowers the rate.
  There is no fix for these yet. See [WhateverXe issue #199](https://github.com/b00t0x/WhateverXe/issues/199) for the investigation; the source patches' commit messages
  still give an older explanation for the kick (a held gate leaving the CSB unread) that our later data didn't support.
  Please attach a diagnostic dump (below) to any report.
- The real-time clock can drift while hibernated on this machine. `RTCMemoryFixup rtcfx_exclude=80-AB` is included because the HP POST RTC error showed up; it doesn't fix the drift.

## Boot-args

| Arg | Why |
|---|---|
| `-disablegfxfirmware` | Host scheduling without GuC (required for WhateverXe on TGL) |
| `-allow3d -igfxdvmt` | WhateverXe: allow Metal; DVMT fix |
| `-wex-noccs` | Compute command streamer off; ended the idle mediaanalysisd GPU hangs |
| `-wex-tgl-stampfix` | Stuck-stamp recovery (WhateverXe #109) |
| `-wex-scanlinekick` | Fork-only, opt-in, **unproven**: when the driver waits on stuck GPU work while holding the GPU workloop, re-runs Apple's own scheduler before falling back to a GPU reset. On in the tested build, but its counters have stayed at 0, so it hasn't been tested by a real hang. Safe to remove. |
| `-wex-scanlineunmask` | Fork-only, **off; don't use it**: an experiment that went with far more GPU resets here |
| `-nopsr` | Panel self-refresh off; fewer GPU resets |
| `-nodisplaysleepDC6 -noDC9 dc6config=0` | Display-wake watchdog fix (WhateverXe #63) |
| `alcid=41` | Audio layout 41 |
| `-hbfxbeta` | HibernationFixup on Tahoe |
| `-ecebeta` | ECEnabler on Tahoe |
| `-btleadv -btlfxallowanyaddr -btleadvnodupfilter` | BTLEAdvFixup / BlueToolFixup |
| `rtcfx_exclude=80-AB` | RTCMemoryFixup range for the HP RTC error |
| `itlawdlintcoal=4 itlawdltxqueue=4096` | ForbiddenItlwm AWDL tuning |
| DEBUG only: `-v keepsyms=1 debug=0x100 msgbuf=1048576 -wex-recorder` and the `-itlawdl*` switches (driver defaults, listed explicitly in the tested config) | Logging |

## Reporting a problem

Boot `EFI-DEBUG`, reproduce, then run `bash tools/g8-diag-dump.sh` (no sudo). It writes `~/Desktop/g8-diag-<date>.zip`
with boot-args, loaded kexts, driver state, the relevant kernel log, and the panic/GPU-reset reports of the last 7 days.
It leaves out serials, UUIDs and MAC addresses. Also attach `EFI/opencore-*.txt` from the ESP if boot itself fails.

## AI-assisted development

I built this setup with help from Anthropic’s Claude and OpenAI’s Codex. I used both for driver development, debugging, ACPI patches, and documentation. I tested the setup on my own EliteBook x360 1040 G8. Some features are still experimental, and I welcome test results from other G8 owners.

## Credits

acidanthera (OpenCore, Lilu, AppleALC, VirtualSMC, HibernationFixup, RTCMemoryFixup, NVMeFix, AMFIPass),
b00t0x (WhateverXe), ForbiddenItlwm authors, OpenIntelWireless (IntelBluetoothFirmware), VoodooI2C and VoodooPS2 teams,
1Revenger1 (ECEnabler), USBToolBox, macintelk (LatSOFAudio), SaqibAlMalik (stampfix), and everyone on WhateverXe #199.
