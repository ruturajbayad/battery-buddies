import AppKit
import IOKit.hidsystem

/// The rules for ignoring the keyboard while you clean it. Kept apart from macOS so every one can be tested.
/// When in doubt it lets keys through: a stray letter is harmless, a dead keyboard is not.
struct KeyRules {
    /// Why the keyboard came back.
    enum End: Equatable { case done, time, escape, locked, asleep, password, stopped, noScreen }
    enum Verdict: Equatable { case swallow, pass, end(End) }
    /// What the Mac is doing, read afresh and never remembered.
    struct Mac { var locked = false, password = false }
    /// How long it lasts, how much longer a key still being wiped can hold it, and how long Esc must be held.
    static let length = 60.0, extra = 3.0, hold = 3.0
    let start: Double
    private(set) var lastKey = -99.0, escape: Double?
    /// Keys that were already down when it began. Their release must reach the app that saw them go down.
    private var before: Set<Int64>, modifiersBefore: Bool
    init(start: Double, down: Set<Int64> = [], modifiers: Bool = false) { self.start = start; before = down; modifiersBefore = modifiers }

    func left(_ t: Double) -> Double { max(0, start + KeyRules.length - t) }
    /// Asked several times a second, key or no key.
    func check(_ t: Double, _ m: Mac) -> End? {
        if m.locked { return .locked }
        if m.password { return .password }
        // a clock that went backwards must never make this last longer
        if t < start || t >= start + KeyRules.length + KeyRules.extra { return .time }
        if t >= start + KeyRules.length, t - lastKey > 0.4 { return .time }
        if let e = escape, t - e >= KeyRules.hold { return .escape }
        return nil
    }
    enum Key { case down(Int64), up(Int64), modifiers(any: Bool), other }
    mutating func key(_ k: Key, _ t: Double, _ m: Mac) -> Verdict {
        if case .down(53) = k { if escape == nil { escape = t } } else if case .up(53) = k { escape = nil }
        if let e = check(t, m) { return .end(e) }
        switch k {
        case let .up(c): if before.remove(c) != nil { return .pass }
        case let .modifiers(any): if modifiersBefore { if !any { modifiersBefore = false }; return .pass }
        case .down: lastKey = t
        case .other: lastKey = t
        }
        return .swallow
    }
}

/// Ignores the keyboard for a minute. It works by standing between the keyboard and other apps, which macOS only allows while this
/// app is running. If it quits or crashes, macOS gives the keyboard back at once; nothing is changed on the Mac. An app that freezes
/// completely would hold on to it, so a tiny helper listens for a sign of life and ends the app after two silent seconds.
final class KeyGuard {
    typealias End = KeyRules.End
    enum Refusal: Equatable { case permission, password, locked, voiceOver, failed }
    /// Waits for a line at least every two seconds. "done" means all is well; silence means the app is frozen, so it is ended.
    private static func helper() -> (Process, FileHandle)? {
        let p = Process(), pipe = Pipe(); p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = ["-c", "while read -r -t 2 x; do [ \"$x\" = done ] && exit 0; done; kill -9 \"$1\"", "bash", "\(getpid())"]
        p.standardInput = pipe; p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        let w = pipe.fileHandleForWriting; _ = fcntl(w.fileDescriptor, F_SETNOSIGPIPE, 1); _ = fcntl(w.fileDescriptor, F_SETFL, O_NONBLOCK)
        guard (try? p.run()) != nil else { return nil }; try? pipe.fileHandleForReading.close(); return (p, w)
    }
    /// False when nobody is listening any more.
    private static func tell(_ h: FileHandle, _ s: String) -> Bool { let b = Array((s + "\n").utf8); return write(h.fileDescriptor, b, b.count) == b.count }
    /// Told once each time, on the main thread.
    var ended: (End) -> Void = { _ in }
    private let lock = NSLock()
    private var rules: KeyRules?, tap: CFMachPort?, loop: CFRunLoop?, turn = 0, watch: [(NotificationCenter, NSObjectProtocol)] = []

    var on: Bool { lock.lock(); defer { lock.unlock() }; return rules != nil }
    var left: Double { lock.lock(); defer { lock.unlock() }; return rules?.left(clock()) ?? 0 }
    private(set) var swallowed = 0
    private var capsBefore = false
    static var caps: Bool {
        get { CGEventSource.flagsState(.hidSystemState).contains(.maskAlphaShift) }
        set {
            let s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass)); guard s != 0 else { return }; defer { IOObjectRelease(s) }
            var c = io_connect_t(0); guard IOServiceOpen(s, mach_task_self_, UInt32(kIOHIDParamConnectType), &c) == KERN_SUCCESS else { return }; IOHIDSetModifierLockState(c, Int32(kIOHIDCapsLockState), newValue); IOServiceClose(c)
        }
    }
    /// Counts time asleep too, so it can't outlive its minute that way.
    var clock: () -> Double = { Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW))/1e9 }
    var mac: () -> KeyRules.Mac = KeyGuard.look
    /// Tests only stop the key presses they made themselves, never yours.
    var only: Int64?

    /// Runs on the cleaning thread, so only calls that are safe there: macOS ends an app that reads keys through AppKit or Carbon off the main thread.
    static func look() -> KeyRules.Mac {
        // no answer counts as locked
        guard let d = CGSessionCopyCurrentDictionary() as? [String: Any] else { return .init(locked: true) }
        let away = d["CGSSessionScreenIsLocked"] as? Bool ?? false, here = d["kCGSSessionOnConsoleKey"] as? Bool ?? false
        return .init(locked: away || !here || CGDisplayIsAsleep(CGMainDisplayID()) != 0, password: d["kCGSSessionSecureInputPID"] != nil)
    }

    func start() -> Refusal? {
        if on { return nil }
        guard AXIsProcessTrusted() else { return .permission }
        let m = mac(); if m.locked { return .locked }; if m.password { return .password }
        // someone who hears the screen steers by keyboard
        if NSWorkspace.shared.isVoiceOverEnabled { return .voiceOver }
        // no helper, no cleaning
        guard let (nurse, line) = KeyGuard.helper(), KeyGuard.tell(line, "here") else { return .failed }
        // key down, key up, modifiers, and the brightness, volume and media keys
        let kinds: [UInt32] = [CGEventType.keyDown.rawValue, CGEventType.keyUp.rawValue, CGEventType.flagsChanged.rawValue, 14]
        guard let p = CGEvent.tapCreate(tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: kinds.reduce(CGEventMask(0)) { $0 | CGEventMask(1) << CGEventMask($1) }, callback: { _, type, e, me in
            Unmanaged<KeyGuard>.fromOpaque(me!).takeUnretainedValue().heard(type, e) ? Unmanaged.passUnretained(e) : nil
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { _ = KeyGuard.tell(line, "done"); return .failed }
        let down = Set((0..<128).filter { CGEventSource.keyState(.combinedSessionState, key: CGKeyCode($0)) }.map(Int64.init))
        let held = !CGEventSource.flagsState(.combinedSessionState).intersection([.maskShift, .maskControl, .maskAlternate, .maskCommand, .maskSecondaryFn]).isEmpty
        capsBefore = KeyGuard.caps
        lock.lock(); rules = KeyRules(start: clock(), down: down, modifiers: held); tap = p; turn += 1; let mine = turn; swallowed = 0; lock.unlock()
        // its own thread, so a busy app can't keep the keyboard
        let t = Thread { [self] in
            let src = CFMachPortCreateRunLoopSource(nil, p, 0); CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
            lock.lock(); let go = turn == mine && rules != nil; if go { loop = CFRunLoopGetCurrent() }; lock.unlock()
            var told = 0.0
            while go { CFRunLoopRunInMode(.defaultMode, 0.1, false); lock.lock(); let live = turn == mine && rules != nil; lock.unlock(); if !live { break }; check(p)
                // the helper is gone: without it, better to stop
                if clock() - told > 0.4 || clock() < told { told = clock(); if !nurse.isRunning || !KeyGuard.tell(line, "here") { stop(.stopped) } }
            }
            CGEvent.tapEnable(tap: p, enable: false); CFMachPortInvalidate(p); _ = KeyGuard.tell(line, "done"); try? line.close()
        }
        t.name = "keyboard cleaning"; t.qualityOfService = .userInteractive; t.start()
        follow(); return nil
    }
    private func check(_ p: CFMachPort) {
        let m = mac(), ok = CGEvent.tapIsEnabled(tap: p); lock.lock(); let e = !ok ? End.stopped : rules?.check(clock(), m); lock.unlock(); if let e { stop(e) }
    }
    /// True to let the key through.
    func heard(_ type: CGEventType, _ e: CGEvent) -> Bool {
        // macOS or the person took the keyboard back: never ask for it again
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { stop(.stopped); return true }
        if let n = only, e.getIntegerValueField(.eventSourceUserData) != n { return true }
        let code = e.getIntegerValueField(.keyboardEventKeycode), k: KeyRules.Key
        switch type {
        case .keyDown: k = .down(code)
        case .keyUp: k = .up(code)
        case .flagsChanged: k = .modifiers(any: !e.flags.intersection([.maskShift, .maskControl, .maskAlternate, .maskCommand, .maskSecondaryFn]).isEmpty)
        default:
            // only the keys along the top (8); the power button and everything else in this group goes through
            // read from the raw event (99: what it is, 149: which key). Turning it into an NSEvent here crashed on Caps Lock
            guard type.rawValue == 14, e.getIntegerValueField(CGEventField(rawValue: 99)!) == 8, (e.getIntegerValueField(CGEventField(rawValue: 149)!) >> 16) & 0xffff != 6 else { return true }; k = .other
        }
        let m = mac(); lock.lock(); let v = rules?.key(k, clock(), m) ?? .pass; if v == .swallow { swallowed += 1 }; lock.unlock()
        switch v { case .swallow: return false; case .pass: return true; case let .end(why): stop(why); return true }
    }
    /// Gives the keyboard back at once, from any thread. Safe to call twice.
    func stop(_ why: End) {
        lock.lock(); guard rules != nil else { lock.unlock(); return }
        rules = nil; let p = tap, l = loop; tap = nil; loop = nil; lock.unlock()
        if let p { CGEvent.tapEnable(tap: p, enable: false) }; if let l { CFRunLoopStop(l) }
        // a wiped Caps Lock must not be left on: the next password would be wrong
        let caps = capsBefore; if only == nil { DispatchQueue.global(qos: .userInteractive).async { if KeyGuard.caps != caps { KeyGuard.caps = caps } } }
        DispatchQueue.main.async { [self] in for (c, o) in watch { c.removeObserver(o) }; watch = []; ended(why) }
    }
    /// macOS also says when these happen. The checks above would notice anyway; this is only sooner.
    private func follow() {
        let w = NSWorkspace.shared.notificationCenter, d = DistributedNotificationCenter.default(), n = NotificationCenter.default
        func on(_ c: NotificationCenter, _ name: Notification.Name, _ e: End) { watch.append((c, c.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in self?.stop(e) })) }
        on(d, .init("com.apple.screenIsLocked"), .locked); on(d, .init("com.apple.screensaver.didstart"), .locked)
        on(w, NSWorkspace.sessionDidResignActiveNotification, .locked); on(w, NSWorkspace.willSleepNotification, .asleep); on(w, NSWorkspace.screensDidSleepNotification, .asleep); on(w, NSWorkspace.willPowerOffNotification, .stopped)
        on(n, NSApplication.willTerminateNotification, .stopped); on(n, NSApplication.didChangeScreenParametersNotification, .noScreen)
    }
}
