// keepcomposite — a tiny always-on-top window that floats over fullscreen
// apps, so WindowServer keeps compositing (the same effect the volume HUD and
// the Accessibility Keyboard have on the fullscreen flicker on the 1040 G8).
//
// Usage:  ./keepcomposite [size_px] [alpha] [corner]
//         size_px  default 2      (side of the square, in points)
//         alpha    default 0.02   (0 < alpha <= 1; 1 = solid black square)
//         corner   default br     (tl, tr, bl, br)
// It has no Dock icon, never takes focus and ignores the mouse.
// Quit it with:  launchctl bootout gui/$(id -u)/org.g8hackintosh.keepcomposite
//                (or pkill -x keepcomposite when run by hand)
import AppKit

let args = CommandLine.arguments
let size = CGFloat(Double(args.count > 1 ? args[1] : "2") ?? 2)
let alpha = CGFloat(Double(args.count > 2 ? args[2] : "0.02") ?? 0.02)
let corner = args.count > 3 ? args[3] : "br"

final class Delegate: NSObject, NSApplicationDelegate {
    var panels: [NSPanel] = []
    func applicationDidFinishLaunching(_ n: Notification) {
        place()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in self?.place() }
    }
    func place() {
        panels.forEach { $0.orderOut(nil) }; panels.removeAll()
        for screen in NSScreen.screens {
            let f = screen.frame
            let x = corner.hasSuffix("l") ? f.minX : f.maxX - size
            let y = corner.hasPrefix("b") ? f.minY : f.maxY - size
            let p = NSPanel(contentRect: NSRect(x: x, y: y, width: size, height: size),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            p.level = .screenSaver                      // above fullscreen apps, like system HUDs
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            p.isOpaque = false
            p.hasShadow = false
            p.ignoresMouseEvents = true
            p.hidesOnDeactivate = false
            p.isReleasedWhenClosed = false
            p.backgroundColor = NSColor.black.withAlphaComponent(alpha)
            p.orderFrontRegardless()
            panels.append(p)
        }
        print("keepcomposite: \(panels.count) panel(s), \(size)pt, alpha \(alpha), corner \(corner)")
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = Delegate()
app.delegate = delegate
app.run()
