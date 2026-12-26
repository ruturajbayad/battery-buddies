import AppKit

/// Works out whether the menu bar is one that stays on screen.
/// macOS has no public way to ask "is this desktop a full-screen app?", so this reads it from SkyLight and assumes "no" if that ever goes away.
enum Spaces {
    private typealias Main = @convention(c) () -> Int32
    private typealias Copy = @convention(c) (Int32) -> Unmanaged<CFArray>?
    private static let lib = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
    private static let main = dlsym(lib, "SLSMainConnectionID").map { unsafeBitCast($0, to: Main.self) }
    private static let copy = dlsym(lib, "SLSCopyManagedDisplaySpaces").map { unsafeBitCast($0, to: Copy.self) }

    static func isFullScreen(_ s: NSScreen) -> Bool { (display(s)?["Current Space"] as? [String: Any])?["type"] as? Int == 4 }
    private static func display(_ s: NSScreen) -> [String: Any]? {
        guard let main, let copy, let all = copy(main())?.takeRetainedValue() as? [[String: Any]] else { return nil }
        var id = ""
        if let n = s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID, let u = CGDisplayCreateUUIDFromDisplayID(n)?.takeRetainedValue() { id = CFUUIDCreateString(nil, u) as String }
        return all.first { $0["Display Identifier"] as? String == id } ?? all.first
    }
    private typealias Shown = @convention(c) (Int32, UInt64) -> Bool
    private static let shown = dlsym(lib, "SLSIsMenuBarVisibleOnSpace").map { unsafeBitCast($0, to: Shown.self) }
    /// Whether the menu bar can be seen right now. Some full-screen apps keep it on screen, others hide it until the pointer reaches the top.
    static func barShows(_ s: NSScreen) -> Bool {
        guard let d = display(s), let now = d["Current Space"] as? [String: Any], now["type"] as? Int == 4 else { return !menuBarAutoHides(s) }
        guard let main, let shown, let id = now["id64"] as? UInt64 else { return false }
        return shown(main(), id)
    }
    /// "Automatically hide and show the menu bar" set to include the desktop.
    static func menuBarAutoHides(_ s: NSScreen) -> Bool {
        UserDefaults.standard.bool(forKey: "_HIHideMenuBar") || s.visibleFrame.maxY >= s.frame.maxY - 1
    }
}
