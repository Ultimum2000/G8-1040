# keepcomposite (optional): fullscreen flicker workaround

**Optional.** Install it only if fullscreen apps or games flicker on your machine. If you don't see
flicker, you don't need it; if you installed it and see no difference, remove it.

On the 1040 G8 some fullscreen apps flicker. The flicker stops whenever something is drawn on top of
the fullscreen app (the volume HUD and the Accessibility Keyboard both stop it), because WindowServer
then keeps compositing instead of handing the screen to the app directly. keepcomposite does that
permanently: it puts a 2x2-point, 2 %-opaque dot at the very top window level in the bottom-right corner
of every screen. It has no Dock icon, never takes focus, ignores the mouse, and follows display changes.
The cost is that fullscreen apps always go through the compositor.

## Install

```
bash build.sh      # optional: rebuilds from source (needs Xcode command line tools)
bash install.sh
```

No sudo and no permissions needed. It copies the binary to `~/Library/G8Tools/`, writes
`~/Library/LaunchAgents/org.g8hackintosh.keepcomposite.plist` (starts at login, restarted if it quits)
and starts it.

To try other values, run it by hand first: `./keepcomposite [size_pt=2] [alpha=0.02] [corner=br]`
(corner: `tl`, `tr`, `bl`, `br`; alpha 1 = solid black square, handy to check it's there). Quit with Ctrl+C.

## Uninstall

```
bash uninstall.sh
```

Stops it and removes the LaunchAgent and the binary.

## Files

| File | |
|---|---|
| `keepcomposite.swift` | Source |
| `keepcomposite` | Prebuilt binary (ad-hoc signed, identifier `org.g8hackintosh.keepcomposite`) |
| `build.sh` | `swiftc` + ad-hoc `codesign` |
| `install.sh` / `uninstall.sh` | Per-user install and removal, no sudo |
