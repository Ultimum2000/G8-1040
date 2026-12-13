// hotkey-agent — user-session action layer for the HP EliteBook x360 1040 G8 Fn row.
//
// Actively taps the F-key codes the SSDT-HOTKEY RMCF map produces and
// performs the bound actions. Codes it does not own pass through untouched.
//   64  F17 <- F1 cap        : second display ? mirror toggle : Stage Manager toggle
//   79  F18 <- F12 cap       : Show Desktop (synthetic Fn+F11, macOS's default
//                              Show Desktop shortcut)
//   105 F13 <- Print Screen  : selection capture (synthetic Cmd+Shift+4)
//   106 F16 <- F8 cap        : mic mute toggle (CoreAudio; LED is a separate
//                              codec-GPIO item, not driven from here)
// F2/F9 caps are deliberately unmapped (EC-autonomous; see SSDT header).
// F11 (airplane mode, F19 release-only) is left alone: the EC toggles the radio
// and ForbiddenItlwm's RF-kill handling follows it.
//
// Requires Input Monitoring permission for the running binary.

import Foundation
import CoreGraphics
import CoreAudio

let logPath = NSString("~/Library/Logs/hotkey-agent.log").expandingTildeInPath

func logLine(_ s: String) {
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd HH:mm:ss"
    let line = "\(f.string(from: Date())) \(s)\n"
    FileHandle.standardOutput.write(line.data(using: .utf8)!)
    if let h = FileHandle(forWritingAtPath: logPath) {
        h.seekToEndOfFile()
        h.write(line.data(using: .utf8)!)
        h.closeFile()
    }
}

// MARK: - synthetic keystrokes

func postKey(_ keycode: Int64, flags: CGEventFlags = []) {
    let src = CGEventSource(stateID: .hidSystemState)
    if let d = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(keycode), keyDown: true) {
        d.flags = flags
        d.post(tap: .cghidEventTap)
    }
    if let u = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(keycode), keyDown: false) {
        u.flags = flags
        u.post(tap: .cghidEventTap)
    }
}

// MARK: - F1 actions

func activeDisplays() -> [CGDirectDisplayID] {
    var n: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &n)
    if n == 0 { return [] }
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(n))
    CGGetActiveDisplayList(n, &ids, &n)
    return ids
}

// WindowManager reads GloballyEnabled only at launch (tested on 26.7.2:
// pref writes land but the screen never follows; relaunching WindowManager
// applies them, both ON and OFF). Its live toggle (AdminXPC
// xpcSetStageManagerEnabled) needs Apple entitlements, so after writing the
// pref we restart WindowManager; launchd brings it back in under 2 s.
func toggleStageManager() {
    let app = "com.apple.WindowManager" as CFString
    let key = "GloballyEnabled" as CFString
    let cur = (CFPreferencesCopyAppValue(key, app) as? NSNumber)?.boolValue ?? false
    CFPreferencesSetAppValue(key, (!cur) as CFBoolean, app)
    CFPreferencesAppSynchronize(app)
    let kill = Process()
    kill.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
    kill.arguments = ["WindowManager"]
    var status: Int32 = -1
    do {
        try kill.run()
        kill.waitUntilExit()
        status = kill.terminationStatus
    } catch {
        logLine("F1: could not run killall: \(error)")
    }
    logLine("F1: Stage Manager \(cur ? "OFF" : "ON") (WindowManager relaunch, killall status \(status))")
}

func toggleMirroring() {
    let ids = activeDisplays()
    let main = CGMainDisplayID()
    let mirrored = ids.contains { $0 != main && CGDisplayMirrorsDisplay($0) != kCGNullDirectDisplay }
    var cfg: CGDisplayConfigRef?
    guard CGBeginDisplayConfiguration(&cfg) == .success, let c = cfg else {
        logLine("F1: mirror toggle: could not begin display configuration")
        return
    }
    for d in ids where d != main {
        CGConfigureDisplayMirrorOfDisplay(c, d, mirrored ? kCGNullDirectDisplay : main)
    }
    let r = CGCompleteDisplayConfiguration(c, .permanently)
    logLine("F1: mirroring \(mirrored ? "OFF" : "ON") (complete result \(r.rawValue))")
}

// One toggle per press: WindowManager needs ~2 s to relaunch, so a second F1
// inside that window is ignored rather than queued.
var lastF1 = Date.distantPast

func f1Action() {
    let now = Date()
    if now.timeIntervalSince(lastF1) < 2.0 {
        logLine("F1: ignored (within 2 s of the last toggle)")
        return
    }
    lastF1 = now
    if activeDisplays().count > 1 {
        toggleMirroring()
    } else {
        toggleStageManager()
    }
}

// MARK: - F8 mic mute

var savedInputVolume: Float32?

func toggleMicMute() {
    var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice,
                                          mScope: kAudioObjectPropertyScopeGlobal,
                                          mElement: kAudioObjectPropertyElementMain)
    var dev = AudioDeviceID(0)
    var size = UInt32(MemoryLayout<AudioDeviceID>.size)
    let s1 = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &dev)
    guard s1 == noErr, dev != 0 else {
        logLine("F8: no default input device (status \(s1))")
        return
    }
    var maddr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute,
                                           mScope: kAudioDevicePropertyScopeInput,
                                           mElement: kAudioObjectPropertyElementMain)
    var mute: UInt32 = 0
    var msize = UInt32(MemoryLayout<UInt32>.size)
    let s2 = AudioObjectGetPropertyData(dev, &maddr, 0, nil, &msize, &mute)
    if s2 == noErr {
        var newVal: UInt32 = mute == 0 ? 1 : 0
        let s3 = AudioObjectSetPropertyData(dev, &maddr, 0, nil, UInt32(MemoryLayout<UInt32>.size), &newVal)
        logLine("F8: mic mute \(mute == 0 ? "ON" : "OFF") (set status \(s3))")
        return
    }
    // Fallback for devices without a mute property: park the input volume.
    var vaddr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar,
                                           mScope: kAudioDevicePropertyScopeInput,
                                           mElement: kAudioObjectPropertyElementMain)
    var vol: Float32 = 0
    var vsize = UInt32(MemoryLayout<Float32>.size)
    let s4 = AudioObjectGetPropertyData(dev, &vaddr, 0, nil, &vsize, &vol)
    guard s4 == noErr else {
        logLine("F8: input device has neither mute nor volume (status \(s4))")
        return
    }
    if vol > 0.0001 {
        savedInputVolume = vol
        var zero: Float32 = 0
        let s5 = AudioObjectSetPropertyData(dev, &vaddr, 0, nil, vsize, &zero)
        logLine("F8: mic mute ON via input volume 0 (was \(vol), set status \(s5))")
    } else {
        var restore = savedInputVolume ?? 0.5
        let s5 = AudioObjectSetPropertyData(dev, &vaddr, 0, nil, vsize, &restore)
        logLine("F8: mic mute OFF via input volume \(restore) (set status \(s5))")
    }
}

// MARK: - event tap

var gTap: CFMachPort?

func tapCallback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let t = gTap { CGEvent.tapEnable(tap: t, enable: true) }
        logLine("tap was disabled; re-enabled")
        return Unmanaged.passUnretained(event)
    }
    guard type == .keyDown || type == .keyUp else {
        return Unmanaged.passUnretained(event)
    }
    let code = event.getIntegerValueField(.keyboardEventKeycode)
    // Held keys: swallow auto-repeat for the codes this agent owns, so one
    // press performs one action.
    if type == .keyDown,
       event.getIntegerValueField(.keyboardEventAutorepeat) != 0,
       [64, 79, 105, 106].contains(code) {
        return nil
    }
    switch (type, code) {
    case (.keyDown, 64):
        DispatchQueue.main.async { f1Action() }
        return nil
    case (.keyDown, 79):
        DispatchQueue.main.async {
            postKey(103, flags: [.maskSecondaryFn])
            logLine("F12: Show Desktop (synthetic F11)")
        }
        return nil
    case (.keyDown, 105):
        DispatchQueue.main.async {
            postKey(21, flags: [.maskCommand, .maskShift])
            logLine("PrtSc: selection capture (synthetic Cmd+Shift+4)")
        }
        return nil
    case (.keyDown, 106):
        DispatchQueue.main.async { toggleMicMute() }
        return nil
    default:
        return Unmanaged.passUnretained(event)
    }
}

// MARK: - main

if !FileManager.default.fileExists(atPath: logPath) {
    FileManager.default.createFile(atPath: logPath, contents: nil)
}

let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap,
                                  place: .tailAppendEventTap,
                                  options: .defaultTap,
                                  eventsOfInterest: mask,
                                  callback: tapCallback,
                                  userInfo: nil) else {
    logLine("FATAL: could not create event tap — Input Monitoring permission missing for this binary")
    exit(1)
}
gTap = tap
let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
logLine("hotkey-agent up")
CFRunLoopRun()
