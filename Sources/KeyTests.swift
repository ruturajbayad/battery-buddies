import AppKit
import Carbon

/// Every way cleaning can begin, go wrong and end, without touching the real keyboard.
func keyRuleTests(_ check: (Bool, String) -> Void) {
    typealias R = KeyRules; let fine = R.Mac(), locked = R.Mac(locked: true), secret = R.Mac(password: true)
    var r = R(start: 100)
    check(r.key(.down(0), 101, fine) == .swallow && r.key(.up(0), 101.1, fine) == .swallow && r.key(.other, 102, fine) == .swallow && r.key(.modifiers(any: true), 102, fine) == .swallow, "a key gets through while cleaning")
    // locked: ends on the clock and on the very first key, at any moment, and the key goes through
    for t in stride(from: 100.0, through: 163, by: 0.5) { var q = R(start: 100); check(q.check(t, locked) == .locked, "locked at \(t): keyboard stays off"); check(q.key(.down(0), t, locked) == .end(.locked), "locked at \(t): first key lost"); check(q.key(.up(0), t, locked) == .end(.locked) && q.key(.other, t, locked) == .end(.locked) && q.key(.modifiers(any: true), t, locked) == .end(.locked), "locked: other keys lost"); check(q.check(t, secret) == .password && q.key(.down(0), t, secret) == .end(.password), "password box at \(t)") }
    check(R(start: 100).check(159.9, fine) == nil, "ends early"); check(R(start: 100).check(160, fine) == .time, "does not end after a minute"); check(R(start: 100).check(99, fine) == .time, "a clock that goes back keeps it on"); check(R(start: 100).check(1e9, fine) == .time, "asleep for long")
    // a cloth still pressing a key: a little longer, never past the limit
    var w = R(start: 100); _ = w.key(.down(3), 159.9, fine); check(w.check(160.1, fine) == nil && w.check(160.4, fine) == .time, "types a letter as it ends")
    var z = R(start: 100), endedAt = 0.0; for i in 0..<2000 { let t = 100 + Double(i)*0.05; if case .end = z.key(.down(3), t, fine) { endedAt = t; break } }; check(endedAt >= 160 && endedAt <= 163.1, "a pressed key keeps it off until \(endedAt)")
    // Esc
    var e = R(start: 100); check(e.key(.down(53), 105, fine) == .swallow && e.check(107.9, fine) == nil && e.check(108, fine) == .escape, "holding Esc does not end it"); var e2 = R(start: 100); _ = e2.key(.down(53), 105, fine); _ = e2.key(.up(53), 106, fine); check(e2.check(120, fine) == nil, "a short Esc ends it"); var e3 = R(start: 100); for i in 0..<20 { _ = e3.key(.down(53), 105 + Double(i)*0.1, fine) }; check(e3.check(108, fine) == .escape, "repeats restart Esc")
    // keys held as it begins must not stay stuck in the app behind
    var h = R(start: 100, down: [0, 55], modifiers: true); check(h.key(.up(0), 101, fine) == .pass && h.key(.up(0), 102, fine) == .swallow, "held key stuck"); check(h.key(.modifiers(any: false), 101, fine) == .pass && h.key(.modifiers(any: true), 102, fine) == .swallow, "held Command stuck")
    // ten thousand random stories: whatever happens, it is over in time and never on while locked
    for _ in 0..<10_000 {
        var q = R(start: 0), t = 0.0, over = false; let lockAt = Double.random(in: 0...80)
        while t < 70 { t += Double.random(in: 0.01...2); let m = R.Mac(locked: t >= lockAt); let ks: [R.Key] = [.down(Int64.random(in: 0..<128)), .up(Int64.random(in: 0..<128)), .modifiers(any: .random()), .other]
            let v: R.Verdict = Bool.random() ? q.key(ks.randomElement()!, t, m) : q.check(t, m).map { .end($0) } ?? .swallow
            if case .end = v { over = true; break }; if t >= lockAt || t > 63 { check(false, "still off at \(t), locked at \(lockAt)"); break } }
        if !over { check(false, "never ended") }
    }
}

/// `--clean-test`: the real thing on this Mac. It only ever stops key presses it made itself, so typing goes on as usual.
private let mark: Int64 = 0xBB77
private func press() { let e = CGEvent(keyboardEventSource: nil, virtualKey: 90, keyDown: false)!; e.setIntegerValueField(.eventSourceUserData, value: mark); e.post(tap: .cghidEventTap) }
func cleanHold() -> Never {
    let g = KeyGuard(); g.only = mark; g.ended = { print("ended \($0)"); exit(3) }; if let r = g.start() { print("refused \(r)"); exit(2) }; print("holding"); fflush(stdout); RunLoop.main.run(); exit(0)
}
func cleanTest() -> Never {
    var bad = 0, n = 0; func check(_ ok: Bool, _ s: String) { n += 1; if !ok { bad += 1; print("FAIL \(s)") } }
    guard AXIsProcessTrusted() else { print("no permission here, so only the rules were tested"); keyRuleTests(check); exit(2) }
    var seen = 0; let box = Unmanaged.passRetained(NSMutableArray()); func wait(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
    let ear = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly, eventsOfInterest: 1 << CGEventMask(CGEventType.keyUp.rawValue), callback: { _, _, e, p in if e.getIntegerValueField(.eventSourceUserData) == mark { Unmanaged<NSMutableArray>.fromOpaque(p!).takeUnretainedValue().add(1) }; return Unmanaged.passUnretained(e) }, userInfo: box.toOpaque())!
    CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, ear, 0), .commonModes); let list = box.takeUnretainedValue()
    /// How many of five presses reach other apps.
    func through() -> Int { seen = list.count; for _ in 0..<5 { press(); wait(0.01) }; wait(0.15); return list.count - seen }
    check(through() == 5, "test presses don't arrive at all")
    let g = KeyGuard(); g.only = mark; var why: [KeyGuard.End] = []; g.ended = { why.append($0) }
    func begin(_ s: String) -> Bool { why = []; g.clock = KeyGuard().clock; g.mac = KeyGuard.look; let r = g.start(); check(r == nil, "\(s): refused \(String(describing: r))"); wait(0.15); let t = through(); check(t == 0, "\(s): \(t) of 5 get through"); return r == nil }
    func over(_ s: String, _ e: KeyGuard.End) { check(!g.on, "\(s): still off"); check(why == [e], "\(s): ended \(why)"); let t = through(); check(t == 5, "\(s): only \(t) of 5 come back") }
    if begin("done") { g.stop(.done); g.stop(.done); wait(0.1); over("done", .done) }
    if begin("locked, no key pressed") { g.mac = { .init(locked: true) }; wait(0.35); over("locked, no key pressed", .locked) }
    if begin("password box") { g.mac = { .init(password: true) }; wait(0.35); over("password box", .password) }
    if begin("time") { let c = g.clock; g.clock = { c() + 61 }; wait(0.6); over("time", .time) }
    if begin("lock message") { DistributedNotificationCenter.default().post(name: .init("bb.none"), object: nil); NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.willSleepNotification, object: nil); wait(0.1); over("sleep message", .asleep) }
    // the app itself hangs while the Mac locks: the keyboard has to come back all the same
    if begin("app hangs") { g.mac = { .init(locked: true) }; Thread.sleep(forTimeInterval: 0.5); check(!g.on, "a hanging app keeps the keyboard"); wait(0.1); over("app hangs", .locked) }
    // every key there is, handled on another thread as in real use. Caps Lock once crashed here. None of these reach the Mac.
    if begin("every key") {
        var events: [(CGEventType, CGEvent, Bool, String)] = []
        for k in 0..<256 { for down in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(k), keyDown: down)!; events.append((down ? .keyDown : .keyUp, e, false, "key \(k)")); let f = e.copy()!; f.type = .flagsChanged; f.flags = k == 57 ? .maskAlphaShift : []; events.append((.flagsChanged, f, false, "modifier \(k)")) } }
        for k in 0..<64 { for s in [0xa00, 0xb00, 0xa01] { let e = NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: 8, data1: k << 16 | s, data2: -1)!.cgEvent!; events.append((CGEventType(rawValue: 14)!, e, k == 6, "top key \(k)")) } }
        for sub in [1, 7, 9, 211] as [Int16] { events.append((CGEventType(rawValue: 14)!, NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: sub, data1: 0, data2: 0)!.cgEvent!, true, "other message \(sub)")) }
        var wrong: [String] = []; let finished = DispatchSemaphore(value: 0)
        Thread { for (t, e, through, name) in events where !(t == .keyUp || t == .flagsChanged) || !name.hasSuffix(" 53") { e.setIntegerValueField(.eventSourceUserData, value: mark); if g.heard(t, e) != through { wrong.append(name) } }; finished.signal() }.start()
        while finished.wait(timeout: .now()) == .timedOut { wait(0.02) }; check(wrong.isEmpty, "wrong for \(Set(wrong).sorted())"); print("\(events.count) kinds of key press handled"); if g.on { g.stop(.done); wait(0.1); over("every key", .done) } else { check(false, "every key: ended \(why)") }
    }
    for _ in 0..<40 { _ = g.start(); g.stop(.done) }; wait(0.3); check(through() == 5 && !g.on, "quick on and off leaves it off"); g.mac = { .init(locked: true) }; check(g.start() == .locked, "starts while locked"); g.mac = { .init(password: true) }; check(g.start() == .password, "starts in a password box")
    // a second copy that is killed, and one that freezes completely
    for (name, sig) in [("killed", SIGKILL), ("frozen", SIGSTOP)] {
        let p = Process(), out = Pipe(); p.executableURL = Bundle.main.executableURL; p.arguments = ["--clean-hold"]; p.standardOutput = out; try! p.run(); _ = out.fileHandleForReading.availableData; wait(0.3)
        let t = through(); check(t == 0, "\(name): \(t) get through before"); kill(p.processIdentifier, sig); let t0 = CACurrentMediaTime(); seen = list.count; while list.count == seen, CACurrentMediaTime() - t0 < 8 { press(); wait(0.1) }
        print(String(format: "%@: keyboard back after %.2f s", name, CACurrentMediaTime() - t0)); check(list.count > seen && CACurrentMediaTime() - t0 < 3.5, "\(name): keyboard does not come back in time"); wait(0.5); let u = through(); check(u == 5, "\(name): \(u) of 5 after"); kill(p.processIdentifier, SIGKILL); p.waitUntilExit()
    }
    // the helper leaves nothing behind, and doesn't end an app that is well
    if begin("longer than the helper waits") { wait(3); check(g.on, "stops by itself"); check(through() == 0, "leaks later on"); g.stop(.done); wait(0.1); over("after the helper", .done) }
    wait(2.5); let ps = Process(), o = Pipe(); ps.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep"); ps.arguments = ["-P", "\(getpid())", "bash"]; ps.standardOutput = o; try! ps.run(); ps.waitUntilExit(); check(ps.terminationStatus == 1, "helpers left running")
    // a real password box, for a moment
    EnableSecureEventInput(); wait(0.15); check(KeyGuard.look().password, "does not notice a password box"); check({ g.mac = KeyGuard.look; return g.start() == .password }(), "starts in a real password box"); DisableSecureEventInput(); wait(0.15); check(!KeyGuard.look().password || IsSecureEventInputEnabled(), "password box never ends")
    if begin("real password box") { EnableSecureEventInput(); wait(0.35); DisableSecureEventInput(); wait(0.15); over("real password box", .password) }
    if let src = try? String(contentsOfFile: "Sources/KeyGuard.swift", encoding: .utf8) { for unsafe in ["NSEvent(cgEvent", "IsSecureEventInputEnabled", "import Carbon"] { check(!src.contains(unsafe), "\(unsafe) is not safe on the cleaning thread") } } else { check(false, "run this from the project folder") }
    keyRuleTests(check); print("Cleaning: \(n) checks, \(bad) failed"); exit(bad == 0 ? 0 : 1)
}
