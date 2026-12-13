# hotkey-agent: HP Fn-row actions on macOS

A small user-level helper that gives the 1040 G8's special keys useful actions in macOS.
It works together with `SSDT-HOTKEY.aml` (v3.1, already in the EFI), which makes VoodooPS2 send
spare F-key codes for those keys. Without that SSDT this helper does nothing.

## Keys

Fn Lock **off** (the default; Fn LED dark):

| Key | SSDT-HOTKEY v3.1 sends | macOS key code | What hotkey-agent does |
|---|---|---|---|
| F1 | F17 | 64 | One display: toggle Stage Manager. Two or more displays: toggle mirroring of the other displays onto the main one. Presses within 2 s of the last are ignored (Stage Manager needs WindowManager to restart). |
| F8 | F16 | 106 | Mute/unmute the default microphone (falls back to input volume 0 and back if the device has no mute control). The key's LED is not driven. |
| F12 | F18 | 79 | Show Desktop (sends Fn+F11, macOS's default Show Desktop shortcut) |
| Print Screen (Fn + Right Shift) | F13 | 105 | Screenshot of a selection (sends Cmd+Shift+4) |
| F11 | F19, key-up only | 80 | Nothing. Airplane mode is done by the laptop's EC, and ForbiddenItlwm's RF-kill handling follows it. |
| F2 (Sure View), F9 (keyboard light), brightness, volume | unchanged | — | Not touched; the EC or macOS handles them. |

Holding a key does one action, not a repeat. Every other key passes through untouched.

Fn Lock **on** (Fn + Left Shift toggles it; Fn LED lit): the row sends plain F1–F12
(for example F1 = 122, F2 = 120, F8 = 100, F9 = 101, F12 = 111). hotkey-agent ignores those, so you get
macOS's normal F-key behaviour (F11 = Show Desktop).

## Install

```
bash build.sh      # optional: rebuilds hotkey-agent from source (needs Xcode command line tools)
bash install.sh
```

`install.sh` needs no sudo. It copies the binary to `~/Library/HotkeyTools/`, writes
`~/Library/LaunchAgents/org.g8hackintosh.hotkey-agent.plist` (starts at login, restarted if it quits),
and starts it.

Then, in **System Settings > Privacy & Security**, add `~/Library/HotkeyTools/hotkey-agent` and switch it on in both:

1. **Input Monitoring** (to see the keys)
2. **Accessibility** (to send Show Desktop / Cmd+Shift+4 and to swallow the remapped keys)

Then restart it: `launchctl kickstart -k gui/$(id -u)/org.g8hackintosh.hotkey-agent`.
Until Input Monitoring is granted it exits at once with `FATAL: could not create event tap` in its log,
and launchd retries every 10 s.

**After any rebuild** the binary's ad-hoc signature changes and macOS forgets the grants: remove the
entry from both panes (the − button), add it again, and restart the agent.

Log: `~/Library/Logs/hotkey-agent.log`.

## Uninstall

```
bash uninstall.sh
```

Stops the agent and removes the LaunchAgent and the binary. Remove the two Privacy & Security entries by hand.
Keeping `SSDT-HOTKEY.aml` without the agent leaves F1, F8, F12 and Print Screen doing nothing (Fn Lock still gives plain F-keys).

## Files

| File | |
|---|---|
| `hotkey-agent.swift` | Source |
| `hotkey-agent` | Prebuilt binary (ad-hoc signed, identifier `org.g8hackintosh.hotkey-agent`) |
| `build.sh` | `swiftc` + ad-hoc `codesign` |
| `install.sh` / `uninstall.sh` | Per-user install and removal, no sudo |
