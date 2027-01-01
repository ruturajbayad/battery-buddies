import AppKit
import IOSurface

private var failures = 0, checks = 0
private func check(_ ok: Bool, _ what: @autoclosure () -> String) { checks += 1; if !ok { failures += 1; print("FAIL \(what())") } }
private func finish(_ name: String) -> Never { print("\(name): \(checks) checks, \(failures) failed"); exit(failures == 0 ? 0 : 1) }

/// `--test`: drawing checks that need no window.
func runDrawingTests() -> Never {
    let st = Stage.shared, names = st.buddies.map(\.name)
    let want = 56
    check(names.count == want, "expected \(want) characters, got \(names.count)")
    check(Set(names).count == names.count, "duplicate names")
    // every character, every battery level, charging or not, light and dark
    for n in names { for level in stride(from: 0, through: 100, by: 1) {
        let c = level % 2 == 0, img = st.image(scene: "bar", buddy: n, dt: 0.07, battery: BatteryState(level: level, plugged: c, charging: c), dark: level % 3 == 0, scale: AppDelegate.zoom)
        check(img != nil, "\(n) drew nothing at \(level)%"); check(st.lastFrameIsFinite, "\(n) bad number at \(level)%"); check(st.savesBalanced, "\(n) unbalanced drawing state at \(level)%")
    } }
    // awkward timing: no time passing, a long stall, a jump between states
    for n in names { for dt in [0, 0.0001, 0.2, 5, 3600] { for s in [BatteryState(level: 0), BatteryState(level: 100, plugged: true, charging: true)] {
        check(st.image(scene: "odd", buddy: n, dt: dt, battery: s, dark: true, scale: AppDelegate.zoom*2, mouse: CGPoint(x: -4000, y: 3000)) != nil && st.lastFrameIsFinite, "\(n) failed with dt \(dt)")
    } } }
    // quick switching between characters in one view
    for i in 0..<600 { check(st.image(scene: "swap", buddy: names[(i * 7) % names.count], dt: 0.04, battery: BatteryState(level: i % 101), dark: false, scale: AppDelegate.zoom) != nil && st.lastFrameIsFinite, "swap \(i)") }
    // unknown name falls back instead of failing
    check(st.image(scene: "x", buddy: "Nobody", dt: 0.1, battery: BatteryState(level: 50), dark: true, scale: 1) != nil, "unknown name")
    check(st.lastError == nil, "script error: \(st.lastError ?? "")")
    // nothing important is cut off: how much of each character falls outside its slot, over 24 seconds
    let zoom = Double(AppDelegate.zoom), k = AppDelegate.zoom*2, left = 46 - Double(AppDelegate.slot + 16)/2/zoom, right = 46 + Double(AppDelegate.slot + 16)/2/zoom, top = 29 - Double(AppDelegate.middle(33, AppDelegate.zoom))/zoom
    for n in names { for s in [BatteryState(level: 68), BatteryState(level: 68, plugged: true, charging: true), BatteryState(level: 12)] {
        var side = 0.0, above = 0.0
        for _ in 0..<160 {
            guard let img = st.image(scene: "bar", buddy: n, dt: 0.15, battery: s, dark: true, scale: k), let d = img.dataProvider?.data, let p = CFDataGetBytePtr(d) else { continue }
            var all = 0.0, out = 0.0, up = 0.0
            for y in 0..<img.height { for x in 0..<img.width {
                let sx = Double(x)/k, sy = Double(y)/k
                if sx >= 21, sx < 67, sy >= 19, sy < 39 { continue } // the battery itself
                let a = p[y*img.bytesPerRow + x*4 + 3]; if a < 100 { continue }
                all += 1; if sx < left - 0.7 || sx > right + 0.7 { out += 1 }; if sy < top - 0.7 { up += 1 }
            } }
            if all > 20 { side = max(side, out/all); above = max(above, up/all) }
        }
        let mode = s.charging ? "charging" : s.level < 20 ? "low" : "battery"
        check(side < 0.12, "\(n) \(mode): \(Int(side*100))% cut off at the sides"); check(above < 0.08, "\(n) \(mode): \(Int(above*100))% cut off at the top")
    } }
    // Battery Saver: right command for the power source, and sensible results
    check(PowerSaver.command(on: true, plugged: false) == "/usr/bin/pmset -b lowpowermode 1", "saver on, battery")
    check(PowerSaver.command(on: false, plugged: true) == "/usr/bin/pmset -c lowpowermode 0", "saver off, charger")
    for on in [true, false] { for plugged in [true, false] {
        var e: NSDictionary?; check(NSAppleScript(source: PowerSaver.setupScript(on: on, plugged: plugged))?.compileAndReturnError(&e) == true, "saver script does not compile: \(e ?? [:])")
    } }
    func sh(_ tool: String, _ args: [String]) -> Int32 { let p = Process(); p.executableURL = URL(fileURLWithPath: tool); p.arguments = args; p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice; try? p.run(); p.waitUntilExit(); return p.terminationStatus }
    var e2: NSDictionary?; check(NSAppleScript(source: PowerSaver.removeScript)?.compileAndReturnError(&e2) == true, "remove script does not compile")
    check(sh("/bin/sh", ["-n", "-c", PowerSaver.setupCommand(on: true, plugged: false)]) == 0, "setup command has a syntax error")
    // the setup writes this exact line: macOS's own checker must accept it, and it must allow only the six commands
    let tmp = NSTemporaryDirectory() + "bb-rule-\(getpid())"
    check(sh("/bin/sh", ["-c", "/usr/bin/printf '%s\\n' '\(PowerSaver.rule())' > '\(tmp)'"]) == 0, "rule not written")
    check((try? String(contentsOfFile: tmp, encoding: .utf8)) == PowerSaver.rule() + "\n", "rule garbled when written"); check(sh("/usr/sbin/visudo", ["-cqf", tmp]) == 0, "macOS rejects the rule")
    try? "not a rule at all\n".write(toFile: tmp, atomically: true, encoding: .utf8); check(sh("/usr/sbin/visudo", ["-cqf", tmp]) != 0, "a broken rule was accepted"); try? FileManager.default.removeItem(atPath: tmp)
    check(PowerSaver.rule().components(separatedBy: "/usr/bin/pmset -").count == 7 && !PowerSaver.rule().contains("*"), "rule allows more than six commands")
    let sv = PowerSaver.shared, now = ProcessInfo.processInfo.isLowPowerModeEnabled
    check(sv.on == now, "saver state differs from the Mac")
    sv.finished(want: !now, status: 1, said: "execution error: User canceled. (-128)"); check(sv.error == nil && sv.on == now && !sv.busy, "cancelling should change nothing")
    sv.finished(want: !now, status: 1, said: "other"); check(sv.error != nil, "failure not reported")
    sv.finished(want: !now, status: 0, said: ""); check(sv.error != nil, "unchanged state not reported")
    sv.finished(want: now, status: 0, said: ""); check(sv.error == nil, "success shows an error")
    // Animation speed: never more than asked for, still when it should be
    for plugged in [true, false] { for saving in [true, false] { for pause in [true, false] { for away in [true, false] { for lively in [true, false] {
        let r = { (p: Pace) in p.rate(plugged: plugged, saving: saving, pauseWhenSaving: pause, away: away, lively: lively) }
        check(r(.lowest) <= r(.balanced) || lively && away, "lowest is faster than balanced"); check(lively || r(.lowest) == 0, "lowest should be still"); check(!away || lively || plugged || r(.balanced) == 0, "balanced should stop when away"); check(!plugged || saving && pause || r(.balanced) >= 30 && r(.smooth) >= 30, "stops on the charger")
        check(!saving || r(.smooth) <= 30, "too fast in Low Power Mode"); check(!(saving && pause) || lively || r(.smooth) == 0, "should pause in Low Power Mode"); check(plugged || r(.balanced) <= 30, "balanced too fast on battery")
    } } } } }
    // Charging that flickers doesn't change the mood; the cable, a full battery and a real stop do
    do {
        let on = BatteryState(level: 79, plugged: true, charging: true, minutes: 50), off = BatteryState(level: 79, plugged: true), out = BatteryState(level: 79), full = BatteryState(level: 100, plugged: true)
        var st = Steady(); check(st.settle(off, after: on, now: 0) == on, "flicker shown"); check(st.settle(off, after: on, now: 19) == on, "flicker shown late"); check(st.settle(off, after: on, now: 20) == off, "real stop hidden"); check(!st.waiting, "still waiting")
        _ = st.settle(off, after: on, now: 30); check(st.settle(on, after: on, now: 31) == on && !st.waiting, "flicker not forgotten"); check(st.settle(off, after: on, now: 51) == on, "old flicker counted")
        check(st.settle(out, after: on, now: 52) == out, "unplugging shown late"); check(st.settle(full, after: on, now: 53) == full, "full shown late"); check(st.settle(on, after: off, now: 54) == on, "charging shown late")
    }
    // A picture that is still on screen is never painted over
    if let f = Frames(scale: 1.6) {
        var held: [IOSurface] = []
        for _ in 0..<5 { if let s = f.render({ _ in }) { s.incrementUseCount(); check(!held.contains { $0 === s }, "painted over a visible picture"); held.append(s) } }
        check(held.count == 5 && f.render({ _ in }) == nil && f.skipped == 1, "painted over a visible picture when all are busy")
        held[2].decrementUseCount(); check(f.render { _ in } === held[2], "free picture not used"); for (i, s) in held.enumerated() where i != 2 { s.decrementUseCount() }
    } else { check(false, "no surfaces") }
    let u0 = Usage.now(); var sum = 0.0; for i in 0..<3_000_000 { sum += sin(Double(i)) }; let u1 = Usage.now(); check(sum.isFinite && u1.cpu > u0.cpu && u1.joules > u0.joules, "energy meter does not count")
    // Updates: Sparkle needs our feed and our key, and the lid switch comes back only right after one
    let info = Bundle.main.infoDictionary ?? [:]; check((info["SUFeedURL"] as? String)?.hasPrefix("https://raw.githubusercontent.com/ruturajbayad/battery-buddies/") == true, "update feed"); check(Data(base64Encoded: Updater.key)?.count == 32, "update key"); check(info["SUEnableAutomaticChecks"] as? Bool == true && info["SUAutomaticallyUpdate"] as? Bool == true, "updates are not automatic"); check(Updater.testFeed == nil, "practice feed in the real app")
    let ud = UserDefaults(suiteName: "local.batterybuddies.test")!; check(!Updater.keepsLid(ud), "keeps the lid with no update"); ud.set(Date(), forKey: "keepLidAfterUpdate"); check(Updater.keepsLid(ud) && !Updater.keepsLid(ud), "lid switch lost after an update"); ud.set(Date().addingTimeInterval(-900), forKey: "keepLidAfterUpdate"); check(!Updater.keepsLid(ud), "an old update turns the lid switch on")
    // Lid: right commands, stops when it should, and the safety net works
    check(LidAwake.command(on: true) == "/usr/bin/pmset -a disablesleep 1" && LidAwake.command(on: false) == "/usr/bin/pmset -a disablesleep 0", "lid commands")
    for on in [true, false] { var e: NSDictionary?; check(NSAppleScript(source: LidAwake.setupScript(on: on))?.compileAndReturnError(&e) == true, "lid script does not compile: \(e ?? [:])") }
    check(sh("/bin/sh", ["-n", "-c", PowerSaver.setupCommand(then: LidAwake.command(on: true))]) == 0, "lid setup has a syntax error")
    for level in 0...100 { for plugged in [true, false] {
        check((LidAwake.reasonToStop(BatteryState(level: level, plugged: plugged), .nominal) != nil) == (!plugged && level < 15), "lid stop at \(level)% plugged \(plugged)")
    } }
    for (h, stop) in [(ProcessInfo.ThermalState.nominal, false), (.fair, false), (.serious, true), (.critical, true)] { check((LidAwake.reasonToStop(BatteryState(level: 90, plugged: true), h) != nil) == stop, "lid heat stop") }
    check(LidAwake.reasonToStop(BatteryState(level: 0, plugged: false, present: false), .nominal) == nil, "a Mac without a battery should not stop")
    check(sh("/bin/sh", ["-n", "-c", LidAwake.letSleep]) == 0, "let-sleep command has a syntax error")
    let mark = NSTemporaryDirectory() + "bb-net-\(getpid())", fm = FileManager.default
    if let (p, _) = LidAwake.guardian(then: "/usr/bin/touch '\(mark)'") { usleep(300_000); check(p.isRunning && !fm.fileExists(atPath: mark), "safety net fired too early"); p.terminate(); p.waitUntilExit(); check(!fm.fileExists(atPath: mark), "safety net fired when cancelled") } else { check(false, "no safety net") }
    if let (p, pipe) = LidAwake.guardian(then: "/usr/bin/touch '\(mark)'") { try? pipe.fileHandleForWriting.close(); p.waitUntilExit(); check(fm.fileExists(atPath: mark), "safety net did not fire") }
    try? fm.removeItem(atPath: mark)
    let lid = LidAwake.shared, was = LidAwake.flag("SleepDisabled")
    lid.finished(want: !was, status: 1, said: "User canceled. (-128)"); check(lid.error == nil && lid.on == was && !lid.busy, "cancelling the lid switch should change nothing")
    lid.finished(want: !was, status: 1, said: "other"); check(lid.error != nil && lid.on == was, "lid failure not reported")
    for mac in [true, false] { for bar in [true, false] {
        check(Look.auto.isDark(mac: mac, bar: bar, fullScreen: false) == mac, "auto should follow the Mac"); check(Look.auto.isDark(mac: mac, bar: bar, fullScreen: true) == bar, "auto should follow a full-screen bar")
        check(!Look.light.isDark(mac: mac, bar: bar, fullScreen: true) && Look.dark.isDark(mac: mac, bar: bar, fullScreen: false), "fixed look ignored")
    } }
    finish("Drawing and settings")
}

/// `--livetest`: runs in the real menu bar, then goes full screen for a few seconds. Saves none of your settings.
final class LiveTest {
    let a: AppDelegate
    private var win: NSWindow?
    init(_ a: AppDelegate) { self.a = a }
    private func at(_ s: Double, _ f: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { f() } }
    private func aligned(_ when: String) {
        let i = a.item.button!.window!.frame, h = a.hang.frame
        check(abs(h.maxY - i.minY) < 0.6 && abs(h.minX - i.minX) < 0.6 && h.width == i.width, "\(when): overhang \(h) not under item \(i)")
        let art = a.barView.window!.convertToScreen(a.barView.convert(a.barView.artFrame, to: nil)), mid = art.maxY - 29*art.width/90
        let want = i.maxY - AppDelegate.middle(i.height, i.height >= 30 ? AppDelegate.zoom : AppDelegate.zoomShort)
        check(abs(mid - want) < 0.6, "\(when): battery centre \(mid), should be \(want)")
    }
    func start() {
        let m = Model.shared, names = Stage.shared.buddies.map(\.name)
        at(1) { [self] in
            let first = a.item.button!.window!.frame
            check(a.hang.isVisible == Spaces.barShows(NSScreen.main!), "overhang wrong at start"); aligned("start")
            for (i, n) in names.enumerated() { at(Double(i)*0.12) { [self] in
                m.buddy = n
                at(0.1) { [self] in check(a.item.button!.window!.frame == first, "\(n) moved the icon: \(first) to \(a.item.button!.window!.frame)"); aligned(n) }
            } }
            at(Double(names.count)*0.12 + 0.4) { [self] in
                // another app is in front during this test, and macOS would close the panel by itself
                a.popover.behavior = .applicationDefined; a.toggle(); at(0.6) { [self] in
                check(a.popover.isShown, "panel did not open"); check(a.item.button!.window!.frame == first, "opening the panel moved the icon")
                m.buddy = "Biscuit"; m.desktop = true
                at(0.5) { [self] in
                    check(a.desk?.isVisible == true, "desktop character did not show"); check(a.item.button!.window!.frame == first, "choosing in the panel moved the icon")
                    m.desktop = false; a.toggle()
                    at(0.6) { [self] in
                        check(!a.popover.isShown, "panel did not close"); check(a.desk?.isVisible == false, "desktop character did not hide"); check(a.popover.contentViewController == nil, "closed panel still in memory")
                        // clicks go to the menu bar button, not the drawing
                        let b = a.item.button!, bw = b.window!, hit = bw.contentView?.superview?.hitTest(NSPoint(x: bw.frame.width/2, y: bw.frame.height/2)) ?? bw.contentView?.hitTest(NSPoint(x: bw.frame.width/2, y: bw.frame.height/2))
                        check(hit != nil && !(hit is BuddyView), "clicks blocked: \(String(describing: hit))"); check(a.hang.ignoresMouseEvents, "overhang blocks clicks")
                        // the icon being moved or resized by the system: the overhang has to follow
                        a.item.length = 90
                        at(0.3) { [self] in
                            aligned("after the icon moved"); a.item.length = AppDelegate.slot
                            at(0.3) { [self] in aligned("after it moved back"); speed() }
                        }
                    }
                }
            } }
        }
    }
    private func speed() {
        let n0 = a.barView.drawn, t0 = clock()
        at(4) { [self] in
            let n = a.barView.drawn - n0, cpu = Double(clock() - t0)/Double(CLOCKS_PER_SEC)/4*100
            print(String(format: "desktop: %.1f frames a second, %.1f%% CPU", Double(n)/4, cpu)); if Spaces.barShows(NSScreen.main!) { check(n > 8, "not animating") } else { print("  skipped, the menu bar is hidden") }; if Stage.shared.lastError != nil { check(false, "script error") }
            still()
        }
    }
    /// On "Lowest" the icon must stop completely, still follow light and dark, and move again when something changes.
    private func still() {
        let m = Model.shared, real = a.barView.dark, before = a.barView.dark()
        var seen = -99.0, hidden = false, n = 0 // you may be using the Mac meanwhile: then a step is skipped, and says so
        let look = Timer(timeInterval: 0.1, repeats: true) { [self] _ in if NSEvent.mouseLocation.y > (NSScreen.main?.frame.maxY ?? 0) - 70 { seen = CACurrentMediaTime() }; if !Spaces.barShows(NSScreen.main!) || !self.a.item.button!.window!.occlusionState.contains(.visible) { hidden = true } }
        RunLoop.main.add(look, forMode: .common)
        m.pace = .lowest
        at(6.5) { [self] in n = a.barView.drawn }
        at(9) { [self] in
            let near = CACurrentMediaTime() - seen < 6.5 // it keeps moving for 3 seconds after the pointer leaves
            print("lowest: \(a.barView.drawn - n) frames in 2.5s" + (near ? " (pointer was at the menu bar)" : "")); if !near { check(a.barView.drawn == n, "still icon keeps drawing") }
            n = a.barView.drawn; a.barView.dark = { !before }
        }
        at(10.2) { [self] in
            let near = CACurrentMediaTime() - seen < 5
            if near { print("light and dark: skipped, pointer was at the menu bar") } else { check(a.barView.drawn > n && a.barView.drawnDark == !before, "still icon ignores light and dark") }; a.barView.dark = real
            hidden = false; n = a.barView.drawn; m.pace = .smooth
        }
        at(12.2) { [self] in
            look.invalidate(); print("moving again: \(Double(a.barView.drawn - n)/2) frames a second"); if hidden { print("  skipped, the menu bar was hidden") } else { check(a.barView.drawn - n > 16, "does not move again") }
            if CommandLine.arguments.contains("--windowed") { finish("Live, without full screen") } else { full() }
        }
    }
    /// Goes in and out of full screen twice. Ten times a second, the overhang must match the desktop you are on, even if you switch yourself.
    private func full() {
        let w = NSWindow(contentRect: NSRect(x: 200, y: 200, width: 600, height: 400), styleMask: [.titled, .resizable, .closable], backing: .buffered, defer: false)
        w.title = "Battery Buddies full-screen test (closes itself)"; w.collectionBehavior = [.fullScreenPrimary]; w.isReleasedWhenClosed = false; w.backgroundColor = .darkGray
        NSApp.setActivationPolicy(.regular); w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); win = w
        var wrong = 0, worst = 0, fullTicks = 0, barTicks = 0, n0 = 0, frames = 0
        let tm = Timer(timeInterval: 0.1, repeats: true) { [self] _ in
            let f = Spaces.isFullScreen(NSScreen.main!)
            if f { if fullTicks > 0, n0 > 0 { frames += a.barView.drawn - n0 }; fullTicks += 1; n0 = a.barView.drawn } else { n0 = 0 }
            let icons = a.item.button!.window!.occlusionState.contains(.visible) // the icons themselves can be hidden mid-switch
            if f, Spaces.barShows(NSScreen.main!) { barTicks += 1 }
            if a.hang.isVisible != (Spaces.barShows(NSScreen.main!) && icons) { wrong += 1; print("  mismatch: full screen \(f), overhang \(a.hang.isVisible), item visible \(a.item.button!.window!.occlusionState.contains(.visible))"); worst = max(worst, wrong) } else { wrong = 0 }
        }
        RunLoop.main.add(tm, forMode: .common)
        for (i, t) in [0.7, 4.2, 6.7, 10.2].enumerated() { at(t) { print("toggle \(i)"); w.toggleFullScreen(nil) } }
        at(13) { [self] in
            tm.invalidate()
            print("full screen for \(Double(fullTicks)/10)s, \(String(format: "%.1f", Double(frames)/max(1, Double(fullTicks)/10))) frames a second, longest mismatch \(Double(worst)/10)s")
            print("menu bar on screen for \(Double(barTicks)/10)s of it"); check(fullTicks > 15, "never reached full screen"); check(barTicks < fullTicks/2, "the menu bar stays in full screen"); check(worst <= 5, "overhang wrong for \(Double(worst)/10)s")
            if !Spaces.isFullScreen(NSScreen.main!) { check(a.hang.isVisible, "overhang did not come back on the desktop"); aligned("after full screen") }
            w.close()
            let n = a.barView.drawn
            at(2) { [self] in
                print("after full screen: \(Double(a.barView.drawn - n)/2) frames a second"); if !Spaces.isFullScreen(NSScreen.main!) { check(a.barView.drawn - n > 20, "animation did not resume") }
                print("left out because surfaces were busy: \(a.barView.skippedFrames), clock rescues: \(a.barView.rescues)"); finish("Live")
            }
        }
    }
}
