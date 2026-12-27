import AppKit
import SwiftUI

private final class Drop: NSObject, NSDraggingInfo {
    let draggingPasteboard: NSPasteboard, draggingLocation: NSPoint
    init(_ b: NSPasteboard, _ p: NSPoint) { draggingPasteboard = b; draggingLocation = p }
    var draggingDestinationWindow: NSWindow?, draggingSourceOperationMask: NSDragOperation = .every, draggedImageLocation = NSPoint.zero, draggedImage: NSImage?, draggingSource: Any?, draggingSequenceNumber = 1, draggingFormation = NSDraggingFormation.default, animatesToDestination = false, numberOfValidItemsForDrop = 1, springLoadingHighlight = NSSpringLoadingHighlight.none
    func slideDraggedImage(to p: NSPoint) {}
    func enumerateDraggingItems(options: NSDraggingItemEnumerationOptions, for v: NSView?, classes: [AnyClass], searchOptions: [NSPasteboard.ReadingOptionKey: Any], using f: (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {}
    func resetSpringLoading() {}
}

/// `--notch folder`: every state as a picture, and checks on how it behaves. Uses its own settings and touches nothing of yours.
func drawNotch(to dir: URL) -> Never {
    var bad = 0, n = 0; func check(_ ok: Bool, _ s: @autoclosure () -> String) { n += 1; if !ok { bad += 1; print("FAIL \(s())") } }
    let name = "local.batterybuddies.notchtest", d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name)
    let v = NotchView(d); v.byHand = true; v.hole = CGSize(width: 185/NotchView.K, height: 32/NotchView.K)
    var t = CACurrentMediaTime(), shot = 0; v.now = { t }
    func run(_ s: Double) { for _ in 0..<Int(s*120) { t += 1/120; v.step(1/120, t) } }
    func wait(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
    func save(_ s: String) {
        wait(0.25); shot += 1; let k: CGFloat = 2, z = v.bounds.size
        let i = Art.image(z, scale: k) { c in
            let g = CGGradient(colorsSpace: nil, colors: [Art.rgb(0xe4e1db), Art.rgb(0x8f8b86)] as CFArray, locations: nil)!; c.drawLinearGradient(g, start: .zero, end: CGPoint(x: z.width, y: z.height), options: [])
            c.R(0, 0, z.width, 32, 0, Art.rgb(0xffffff, 0.35)); v.layer!.render(in: c)
        }
        try! NSBitmapImageRep(cgImage: i!).representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(String(format: "n%02d-%@.png", shot, s)))
    }
    let now = Date(); v.battery = BatteryState(level: 68, minutes: 177); v.drawAll(); run(2); save("idle")
    check(v.step(1/120, t), "does not come to rest"); check(!v.owns(CGPoint(x: 100, y: 200)), "blocks clicks behind it"); check(v.owns(CGPoint(x: 450, y: 20)), "does not take its own clicks")
    // tail
    v.tug(CGPoint(x: v.tip.x + 20, y: 210)); run(0.6); save("pull"); let m = v.pulled; check(m >= 20 && m <= 40, "pulled \(m)"); v.release(m, moved: 90); run(1.5); save("timer"); check(v.focus?.total == Double(m)*60, "timer not set")
    check(NotchView(d).focus == v.focus, "timer lost after a restart"); v.tug(CGPoint(x: v.tip.x, y: v.tip.y + 4)); v.tug(CGPoint(x: v.tip.x, y: 60)); check(v.pulled == 0, "small pull should not set a timer"); v.release(0, moved: 40); check(v.focus == nil, "letting go at the top should stop it")
    // files
    let f = FileManager.default.temporaryDirectory.appendingPathComponent("bb-notch-\(getpid())"), home = URL(fileURLWithPath: FileManager.default.currentDirectoryPath); try! FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
    let real = ["designs/hero.png", "README.md", "build.sh"].map { home.appendingPathComponent($0) }.filter { FileManager.default.fileExists(atPath: $0.path) }, temp = f.appendingPathComponent("Shot.txt"); try! "x".write(to: temp, atomically: true, encoding: .utf8)
    v.go(.drop); run(0.6); save("drop"); v.keep(real + [temp]); wait(1); run(1.5); check(v.mode == .idle && v.pocket.sheets.count == real.count + 1, "files not kept: \(v.pocket.sheets.count)"); save("kept")
    check(v.pocket.sheets.last?.mine == true && v.pocket.sheets.last?.url != temp, "temporary file not copied"); check(FileManager.default.fileExists(atPath: temp.path), "original touched")
    v.keep(real); check(v.pocket.sheets.count == real.count + 1, "same file twice"); v.pointer(CGPoint(x: -500, y: 400)); run(2); v.pointer(CGPoint(x: 450, y: v.hole.height + 12)); run(0.15); check(!v.reveal, "files come out when the pointer only passes by"); run(1.2); check(v.reveal, "files do not come out"); save("files")
    // one move in, then they stay put: opening, closing and a pointer left at the drop must not send them back and forth
    v.pointer(CGPoint(x: -500, y: 400)); run(2); let tucked = v.pocket.sheets.map { $0.y.v }; func still(_ s: String) { check(zip(v.pocket.sheets, tucked).allSatisfy { abs($0.y.v - $1) < 2 }, "files move: \(s)") }
    for m in [NotchView.Mode.open, .about, .custom, .drop, .idle] { v.go(m); for _ in 0..<12 { run(0.05); still("\(m)") } }
    v.go(.idle); run(1); v.pointer(CGPoint(x: 420, y: v.hole.height + 14)); v.go(.drop); run(0.4); v.keep(real); for _ in 0..<40 { run(0.05); still("after a drop") }; check(!v.reveal && v.mode == .idle, "opens again right after a drop")
    v.pointer(CGPoint(x: -500, y: 400)); run(1); v.pointer(CGPoint(x: 450, y: v.hole.height + 12)); run(1); check(v.reveal, "files stay stuck after a drop"); v.pointer(CGPoint(x: -500, y: 400)); run(1)
    check(Pocket(d).sheets.count == real.count + 1, "files lost after a restart")
    let mine = v.pocket.sheets.last!; try? FileManager.default.removeItem(at: mine.url); for s in v.pocket.sheets { v.pocket.remove(s) }; check(real.allSatisfy { FileManager.default.fileExists(atPath: $0.path) }, "original deleted"); rmdir(mine.url.deletingLastPathComponent().path); try? FileManager.default.removeItem(at: f)
    // a real drop, with a stand-in for the mouse
    let b = NSPasteboard(name: NSPasteboard.Name("bb-test-\(getpid())")); b.clearContents(); b.writeObjects(real.map { $0 as NSURL })
    let far = Drop(b, CGPoint(x: 300, y: 40)), close = Drop(b, CGPoint(x: 324, y: v.bounds.height - 30))
    v.go(.idle); check(v.draggingEntered(far) == [] && v.mode == .idle, "opens for a file far away"); check(v.draggingUpdated(close) == .copy && v.mode == .drop, "does not open for a file"); check(v.draggingUpdated(far) == [] && v.mode == .idle, "stays open when the file leaves")
    _ = v.draggingUpdated(close); check(v.performDragOperation(close) && v.pocket.sheets.count == real.count && v.mode == .idle, "drop not kept"); for s in v.pocket.sheets { v.pocket.remove(s) }
    for i in 0..<12 { let u = home.appendingPathComponent("Sources"), all = try! FileManager.default.contentsOfDirectory(at: u, includingPropertiesForKeys: nil); v.keep([all[i % all.count]]) }; check(v.pocket.sheets.count == Pocket.most, "holds more than it should: \(v.pocket.sheets.count)"); check(v.draggingUpdated(close) == [], "takes a file when full")
    wait(1.5); v.go(.idle); run(1.5); v.pointer(CGPoint(x: -500, y: 400)); run(1); v.pointer(CGPoint(x: 450, y: v.hole.height + 12)); run(1.2); save("files-full"); for s in v.pocket.sheets { v.pocket.remove(s) }; b.releaseGlobally()
    let host = NSHostingView(rootView: Panel(page: .settings).background(Color(nsColor: .windowBackgroundColor))); host.frame.size = host.fittingSize; wait(0.5); host.layoutSubtreeIfNeeded()
    if let r = host.bitmapImageRepForCachingDisplay(in: host.bounds) { host.cacheDisplay(in: host.bounds, to: r); try! r.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("settings.png")) }
    Model.shared.battery = BatteryState(level: 68, minutes: 177)
    let told = NSHostingView(rootView: Panel(about: true).background(Color(nsColor: .windowBackgroundColor))); told.frame.size = told.fittingSize; wait(0.5); told.layoutSubtreeIfNeeded()
    if let r = told.bitmapImageRepForCachingDisplay(in: told.bounds) { told.cacheDisplay(in: told.bounds, to: r); try! r.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("about-panel.png")) }
    // the scroll bar never covers a switch or a button, whichever kind of scroll bar the Mac uses
    for (style, sn) in [(NSScroller.Style.overlay, "overlay"), (.legacy, "legacy")] { for page in [Panel.Page.settings, .characters] {
        let pv = NSHostingView(rootView: Panel(page: page).background(Color(nsColor: .windowBackgroundColor))); pv.frame.size = pv.fittingSize
        let pw = NSWindow(contentRect: NSRect(x: -9000, y: -9000, width: pv.frame.width, height: pv.frame.height), styleMask: .borderless, backing: .buffered, defer: false); pw.isReleasedWhenClosed = false; pw.contentView = pv; pw.orderFrontRegardless(); wait(0.5)
        func all(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(all) }
        let scroll = all(pv).compactMap { $0 as? NSScrollView }.filter { $0.hasVerticalScroller }; check(!scroll.isEmpty, "no list to check")
        for sv in scroll { sv.scrollerStyle = style; sv.tile(); pv.layoutSubtreeIfNeeded(); wait(0.3)
            guard let bar = sv.verticalScroller, let doc = sv.documentView else { check(false, "no scroll bar"); continue }; let b = bar.convert(bar.bounds, to: pv), vis = sv.convert(sv.bounds, to: pv)
            check(vis.maxX <= pv.bounds.maxX + 0.5 && b.maxX <= pv.bounds.maxX + 0.5, "\(sn): scroll bar cut off")
            let parts = all(doc).filter { $0 is NSControl }.map { $0.convert($0.bounds, to: pv) }; for p in parts { check(p.maxX <= b.minX + 0.5, "\(page) \(sn): something ends at \(p.maxX), under the scroll bar at \(b.minX)") }
            print("\(page) \(sn): scroll bar from \(b.minX), \(parts.count) controls end by \(parts.map(\.maxX).max() ?? 0)"); if style == .overlay { sv.flashScrollers(); bar.alphaValue = 1 }; wait(0.1) }
        if let r = pv.bitmapImageRepForCachingDisplay(in: pv.bounds) { pv.cacheDisplay(in: pv.bounds, to: r); try! r.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("list-\(page)-\(sn).png")) }; pw.orderOut(nil)
    } }
    // the Done button, in the same kind of window but out of sight, with a click that is only sent to that window
    var clicks = 0; let cv = Cleaner.First(rootView: CleanView(cleaner: .shared, left: 42, back: false, act: { clicks += 1 })); cv.frame = NSRect(x: 0, y: 0, width: 1100, height: 720)
    let cw = Overlay(cv, level: .normal, clickThrough: false); cw.isMovableByWindowBackground = false; cw.setFrameOrigin(NSPoint(x: -9000, y: -9000)); cw.orderFrontRegardless(); wait(0.5)
    func click(_ p: NSPoint) { for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] { cw.sendEvent(NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: cw.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!); wait(0.05) } }
    click(NSPoint(x: 550, y: 229)); wait(0.2); check(clicks == 1, "Done does not answer: \(clicks)"); click(NSPoint(x: 100, y: 100)); wait(0.1); check(clicks == 1, "a click elsewhere ends it"); cw.orderOut(nil)
    for (n, b) in [("clean", false), ("clean-back", true)] {
        let c = NSHostingView(rootView: CleanView(cleaner: .shared, left: 42, back: b)); c.frame.size = CGSize(width: 1100, height: 720); wait(0.4); c.layoutSubtreeIfNeeded()
        if let r = c.bitmapImageRepForCachingDisplay(in: c.bounds) { c.cacheDisplay(in: c.bounds, to: r); try! r.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(n + ".png")) }
    }
    v.pointer(CGPoint(x: -500, y: 400)); run(1)
    // slides along the edge of the trackpad, 125 by 77 mm
    func slide(_ from: CGPoint, _ to: CGPoint, extra: Int? = nil, allowed: Bool = true) -> [EdgeSlide.Event] {
        var e = EdgeSlide(), out: [EdgeSlide.Event] = []
        for i in 0...60 { let u = CGFloat(i)/60; var f = [EdgeSlide.Finger(id: 1, x: from.x + (to.x - from.x)*u, y: from.y + (to.y - from.y)*u)]; if let x = extra, i >= x { f.append(.init(id: 2, x: 60, y: 40)) }; out += e.feed(f, width: 125, landing: { allowed }) }
        out += e.feed([], width: 125); return out
    }
    func total(_ e: [EdgeSlide.Event]) -> CGFloat { e.reduce(0) { if case let .move(d) = $1 { return $0 + d }; return $0 } }
    let up = slide(CGPoint(x: 121, y: 10), CGPoint(x: 120, y: 60)), dn = slide(CGPoint(x: 4, y: 60), CGPoint(x: 5, y: 10))
    check(up.first == .begin(.right) && up.last == .end && abs(total(up) - 46/62) < 0.03, "right edge \(total(up))"); check(dn.first == .begin(.left) && dn.last == .end && total(dn) < -0.7, "left edge \(total(dn))")
    for (w, e) in [("middle", slide(CGPoint(x: 60, y: 10), CGPoint(x: 60, y: 60))), ("from the middle to the edge", slide(CGPoint(x: 100, y: 10), CGPoint(x: 124, y: 60))), ("sideways", slide(CGPoint(x: 121, y: 30), CGPoint(x: 90, y: 33))), ("slanting", slide(CGPoint(x: 121, y: 10), CGPoint(x: 90, y: 50))), ("a tap", slide(CGPoint(x: 121, y: 30), CGPoint(x: 121.5, y: 31))), ("two fingers", slide(CGPoint(x: 121, y: 10), CGPoint(x: 121, y: 60), extra: 0)), ("typing", slide(CGPoint(x: 121, y: 10), CGPoint(x: 121, y: 60), allowed: false))] { check(e.isEmpty, "edge slide starts by mistake: \(w)") }
    let second = slide(CGPoint(x: 121, y: 10), CGPoint(x: 121, y: 60), extra: 30); check(second.filter { $0 == .end }.count == 1 && total(second) < 0.5, "a second finger does not stop it")
    // sixteen clicks over the whole range, none from a trembling finger, a stronger one at each end
    var s16 = Steps(0), ticks = 0, tops = 0; for _ in 0..<2100 { switch s16.move(0.0005) { case .step?: ticks += 1; case .limit?: tops += 1; default: break } }; check(ticks >= 15 && ticks <= 16 && tops == 1 && s16.value == 1, "clicks \(ticks), ends \(tops)")
    var shaky = Steps(0.5), chatter = 0; for i in 0..<400 { if shaky.move(i % 2 == 0 ? 0.006 : -0.006) != nil { chatter += 1 } }; check(chatter == 0, "a resting finger clicks \(chatter) times"); var dim = Steps(0.2, least: 0.03); _ = dim.move(-1); check(dim.value == 0.03, "screen can go black")
    // the whole way through with a stand-in volume, so nothing on this Mac changes
    let ed = Edges(); var vol: CGFloat = 0.4; ed.read = { $0 == .volume ? vol : nil }; ed.write = { _, x in DispatchQueue.main.async { vol = x } }; ed.show = { v.show($0, $1) }
    ed.take(.begin(.right)); for _ in 0..<20 { ed.take(.move(0.01)); wait(0.01) }; ed.take(.end); wait(0.2); check(abs(vol - 0.6) < 0.01, "volume ended at \(vol)")
    ed.take(.begin(.left)); ed.take(.move(0.2)); ed.take(.end); check(abs(vol - 0.6) < 0.01, "changes the wrong thing")
    // the pointer is held from the first small move until the finger lifts, and never for other touches
    func holds(_ to: CGPoint, second: Bool = false) -> [Bool] { var e = EdgeSlide(), h: [Bool] = []; for i in 0...50 { let u = CGFloat(i)/50; var f = [EdgeSlide.Finger(id: 1, x: 121 + (to.x - 121)*u, y: 20 + (to.y - 20)*u)]; if second, i > 25 { f.append(.init(id: 2, x: 60, y: 40)) }; _ = e.feed(f, width: 125); h.append(e.holding) }; _ = e.feed([], width: 125); h.append(e.holding); return h }
    let h1 = holds(CGPoint(x: 121, y: 60)); check(h1[..<50].firstIndex(of: true)! <= 2 && !h1.last! && h1[2...50].allSatisfy { $0 }, "pointer held late or let go early"); check(!holds(CGPoint(x: 80, y: 24)).contains(true), "holds the pointer when moving sideways"); check(holds(CGPoint(x: 121, y: 60), second: true)[30...].allSatisfy { !$0 }, "holds the pointer with two fingers")
    check(v.mode == .level && abs(v.level.value - 0.6) < 0.01, "level not shown"); run(0.6); save("volume"); v.show(.volume, 0); run(0.5); save("muted"); v.show(.volume, 1); run(0.5); save("loudest"); v.show(.brightness, 0.72); run(0.5); save("brightness")
    v.say(.init(title: "Later", text: "", mood: .open), for: 5); check(v.mode == .level, "a message interrupts"); run(1.4); check(v.mode == .idle, "level stays: \(v.mode)"); wait(0.8); check(v.mode == .alert, "message lost"); v.close(); run(2)
    v.pointer(CGPoint(x: 450, y: 100)); v.go(.open); run(0.5); v.show(.volume, 0.5); check(v.mode == .open, "closes what you are using"); v.pointer(CGPoint(x: -500, y: 400)); run(2); wait(0.5); check(v.step(1/120, t), "does not come to rest after a level")
    // the open notch
    let hour = Calendar.current.dateInterval(of: .hour, for: now)!.start
    v.meeting = .init(name: "Design review", start: hour.addingTimeInterval(2*3600), end: now.addingTimeInterval(200*60), link: nil); v.hog = .init(pid: 0, name: "Google Chrome", watts: 4, minutes: 48); v.canAsk = false
    v.pointer(CGPoint(x: 450, y: 30)); v.go(.open); run(1.5); save("open"); check(v.headline.1.contains("short of"), v.headline.1); v.pointer(CGPoint(x: 250, y: 309)); save("over")
    _ = v.accessibilityChildren()!.compactMap { $0 as? NSAccessibilityElement }.first { $0.accessibilityLabel() == "How this time is worked out" }?.accessibilityPerformPress(); run(1); check(v.mode == .about, "the i does nothing"); save("about"); v.go(.open); run(1)
    var cleans = 0; let wasClean = v.onClean; v.onClean = { cleans += 1 }; v.pointer(CGPoint(x: 450 + 239, y: 309)); run(0.3); save("clean-button")
    v.accessibilityChildren()!.compactMap { $0 as? NSAccessibilityElement }.filter { $0.accessibilityLabel() == "Clean your keyboard" }.forEach { _ = $0.accessibilityPerformPress() }; check(cleans == 1, "clean button does nothing"); v.onClean = wasClean
    for s in ["Allow Battery Buddies in Accessibility, then try again.", "A password box is open. Close it and try again.", "In Accessibility, turn Battery Buddies off and on."] { check(Art.wide(s, 17, .medium) <= 440, "cut off: \(s)") }
    var quit = 0; v.onQuit = { quit += 1 }; let kids = v.accessibilityChildren()!.compactMap { $0 as? NSAccessibilityElement }; _ = kids.first { $0.accessibilityLabel()?.hasPrefix("Quit") == true }?.accessibilityPerformPress(); check(quit == 1, "quit button does nothing")
    v.focus = .init(total: 1500, end: Date().addingTimeInterval(900)); v.saver = true; v.awake = true; v.meeting = .init(name: "Weekly planning with the whole product team", start: hour.addingTimeInterval(1800), end: hour.addingTimeInterval(5400), link: nil); v.hog = .init(pid: 0, name: "Visual Studio Code – Insiders", watts: 4, minutes: 110); v.drawAll(); save("open-full"); v.awake = false; v.hog = .init(pid: 0, name: "Google Chrome", watts: 4, minutes: 48); v.drawAll(); save("open-tight"); v.focus = nil; v.awake = true; v.drawAll(); save("open-on")
    v.focus = nil; v.saver = false; v.awake = false; v.meeting = nil; v.hog = nil; v.canAsk = true; v.battery = BatteryState(level: 66, minutes: 458); v.drawAll(); save("open-plain"); v.battery = BatteryState(level: 41, plugged: true, charging: true, minutes: 72); v.drawAll(); run(0.3); save("open-charging")
    v.battery = BatteryState(level: 68, minutes: nil); v.drawAll(); save("open-unknown"); v.pointer(CGPoint(x: 450, y: 30)); v.go(.custom); run(1); save("custom"); v.look.eyes = .cat; v.look.colour = 1; v.look.right = .meter; run(0.5); save("custom-2"); check(NotchLook(d) == v.look, "look not saved")
    v.pointer(CGPoint(x: 900, y: 460)); v.go(.idle); run(2); save("idle-cat"); v.look.right = .none; v.look.tail = false; run(2); save("idle-bare"); v.look = NotchLook()
    // messages
    v.battery = BatteryState(level: 12, minutes: 31); v.say(.init(title: "12% left", text: "About 31 min at this pace.", mood: .half, button: "Turn on Battery Saver")); run(1); save("low")
    v.close(); run(2); save("idle-low"); v.battery = BatteryState(level: 68, minutes: 100)
    v.say(NotchHost.note(for: .init(name: "Weekly planning with the whole product team", start: Date().addingTimeInterval(300), end: Date().addingTimeInterval(9000), link: URL(string: "https://zoom.us/j/1")), v.battery) {}); run(1); save("meeting"); v.close(); run(1)
    v.finish(.init(total: 1500, end: now)); run(1); save("done"); v.close(); run(1); v.pointer(CGPoint(x: 450, y: 30)); v.go(.open); v.say(.init(title: "x", text: "y", mood: .open)); check(v.mode == .open && v.waiting != nil, "a message interrupts the open notch"); v.pointer(CGPoint(x: 900, y: 460)); v.go(.idle); wait(0.7); check(v.mode == .alert, "the message never came"); v.close(); run(1)
    // links: real calls only
    check(Day.link(["Room 4", "Join: https://us02web.zoom.us/j/123?pwd=x"])?.host == "us02web.zoom.us", "zoom link"); check(Day.link(["https://meet.google.com/abc-defg-hij"]) != nil, "meet link")
    for u in ["https://evil.com/zoom.us", "http://zoom.us/j/1", "https://zoom.us.evil.com/j", "https://zoom.us@evil.com/j", "https://notzoom.us/j"] { check(Day.link([u]) == nil, "accepts \(u)") }
    for (n, w) in [("Google Chrome", "Chrome"), ("Visual Studio Code", "VS Code"), ("Microsoft Teams", "Teams"), ("Safari", "Safari"), ("Google ", "Google ")] { check(Energy.Hog(pid: 0, name: n, watts: 1, minutes: 1).short == w, "short name of \(n)") }
    check(Energy.gain(left: 180, app: 2, total: 8) == 60 && Energy.gain(left: 180, app: 9, total: 8) == 180 && Energy.gain(left: 100, app: 1, total: 0) == 0, "gain sums")
    for l in stride(from: 0, through: 100, by: 1) { for p in [true, false] { for m in [nil, 1, 59, 60, 61, 400, 1500] as [Int?] { v.battery = BatteryState(level: l, plugged: p, charging: p && l < 100, minutes: m); check(!v.headline.0.isEmpty, "no headline") } } }
    // time left: a day of bursts, five quiet minutes then five busy ones. macOS's way swings; ours must not
    func day(_ d: UserDefaults, hours: Double, start: Double = 5000, _ use: (Double) -> Double, each: (Double, Double, Int) -> Void) { // use: mAh an hour
        let f = Forecast(d); var c = start, w = 1e9 + Double.random(in: 0...1) , s = 0.0
        while s < hours*3600, c > 200 { let u = use(s); if let m = f.minutes(BatteryState(level: Int(c/50), minutes: Int(c/u*60)), .init(charge: c.rounded(), full: 5000, awake: s, wall: w), saving: false) { each(s, c, m) }; c -= u/60; s += 60; w += 60 }
    }
    func clean() { d.removeObject(forKey: "usualUse"); d.removeObject(forKey: "recentUse") }
    let bursts = { (s: Double) in Int(s/300) % 2 == 0 ? 300.0 : 900.0 }; var ends: [Double] = [], worst = 0.0
    clean(); day(d, hours: 5, bursts) { s, c, m in if s > 3600 { let real = (c - 100)/600*60; worst = max(worst, abs(Double(m) - real)/real); ends.append(s/60 + Double(m)) } }
    var changes = 0; for (a, b) in zip(ends, ends.dropFirst()) where abs(a - b) > 3 { changes += 1 }
    print(String(format: "time left with bursts: off by %.0f%% at worst, changed its mind %d times in 4 hours", worst*100, changes)); check(worst < 0.15, "estimate off by \(worst)"); check(changes <= 4, "estimate twitches: \(changes)")
    clean(); var steady = 0.0; day(d, hours: 4, { _ in 500 }) { s, c, m in if s > 600 { steady = max(steady, abs(Double(m) - (c - 100)/500*60)/((c - 100)/500*60)) } }; check(steady < 0.08, "steady use off by \(steady)")
    do { clean(); let f = Forecast(d), b = BatteryState(level: 60, minutes: 300); check(f.pace == nil && f.story(b).count == 3, "has a pace before measuring")
        for i in 0..<60 { _ = f.minutes(b, .init(charge: 3000 - Double(i)*500/60, full: 5000, awake: Double(i)*60, wall: 1e9 + Double(i)*60), saving: false) }
        check(f.pace.map { abs($0.percent - 10) < 1.2 && $0.minutes >= 35 } ?? false, "wrong pace: \(String(describing: f.pace))"); print(f.story(b)[0]); check(f.story(BatteryState(level: 60, plugged: true, charging: true, minutes: 40)).count == 2, "charging story") }
    // the pace really changes: it has to notice within the hour
    clean(); var after = 0; day(d, hours: 3.1, { $0 < 7200 ? 300 : 1000 }) { s, _, m in if s >= 3*3600 { after = m } }; check(after > 0 && after < 280, "does not notice heavier use: \(after)")
    do { clean(); let f = Forecast(d), b = BatteryState(level: 60, minutes: 300); _ = f.minutes(b, .init(charge: 3000, full: 5000, awake: 0, wall: 1e9), saving: false); let x = f.minutes(b, .init(charge: 2900, full: 5000, awake: 60, wall: 1e9 + 30000), saving: false)!; check(x > 240, "sleep counted as use: \(x)")
        check(f.minutes(BatteryState(level: 60, plugged: true, minutes: nil), nil, saving: false) == nil && f.rate == nil, "keeps going on the charger"); check(f.minutes(b, nil, saving: false) == 300, "no battery details should fall back to macOS") }
    if let s = Forecast.now() { print("battery now: \(Int(s.charge)) of \(Int(s.full)) mAh"); check(s.charge > 0 && s.charge <= s.full*1.1, "odd reading") } else { print("no battery details on this Mac") }
    clean(); d.removePersistentDomain(forName: name); print("Notch: \(n) checks, \(bad) failed, \(shot) pictures"); exit(bad == 0 ? 0 : 1)
}

extension NotchHost {
    /// On the real screen, with made-up clicks sent only to this window. About 35 seconds.
    func liveTest() {
        var bad = 0, n = 0; func check(_ ok: Bool, _ s: String) { n += 1; if !ok { bad += 1; print("FAIL \(s)") } }
        func at(_ s: Double, _ f: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f) }
        guard let p = panel, let s = NotchHost.screen, p.isVisible else { print("no notch on screen (full screen, or no notch)"); exit(2) }
        view.onQuit = { print("quit pressed") }; view.onSaver = {}; view.onAskDay = {}
        func send(_ t: NSEvent.EventType, _ u: CGPoint) { p.sendEvent(NSEvent.mouseEvent(with: t, location: CGPoint(x: u.x*NotchView.K, y: p.frame.height - u.y*NotchView.K), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: p.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!) }
        let mid = (s.auxiliaryTopLeftArea!.maxX + s.auxiliaryTopRightArea!.minX)/2
        check(abs(p.frame.midX - mid) <= 0.5 && p.frame.maxY == s.frame.maxY, "not over the notch: \(p.frame), middle \(mid)"); check(p.ignoresMouseEvents, "blocks clicks at start")
        print("notch \(view.hole.width*NotchView.K) x \(view.hole.height*NotchView.K)")
        var a = Usage.now(), f0 = 0
        func lit(_ w: String) { print("  \(w): screen \(CGDisplayIsAsleep(CGMainDisplayID()) != 0 ? "asleep" : "on"), notch \(p.occlusionState.contains(.visible) ? "can be seen" : "covered"), full screen \(Spaces.isFullScreen(s)), \(view.frames) frames so far, moving \(view.moving)") }
        for t in [1, 3, 8, 14, 16, 18] as [Double] { at(t) { lit("\(Int(t))s") } }
        at(3) { [self] in a = Usage.now(); f0 = view.frames }
        at(15) { [self] in
            let b = Usage.now(), d = b.time - a.time; print(String(format: "quiet: %.1f frames/s, CPU %.2f%%, %.1f mW, %.0f wake-ups/s", Double(view.frames - f0)/d, (b.cpu - a.cpu)/d*100, (b.joules - a.joules)/d*1000, (b.wakes - a.wakes)/d)); check((b.cpu - a.cpu)/d < 0.05, "uses too much while quiet")
            view.look.hover = false; send(.leftMouseDown, CGPoint(x: 450, y: 30)); let t0 = CACurrentMediaTime(); send(.leftMouseUp, CGPoint(x: 450, y: 30)); let ms = (CACurrentMediaTime() - t0)*1000; print(String(format: "opening held things up for %.0f ms", ms)); check(ms < 40, "opening is held up"); f0 = view.frames; a = Usage.now(); check(view.mode == .open, "a click does not open it"); at(0.4) { [self] in let d = Usage.now().time - a.time; print(String(format: "opening: %.0f frames/s over %.2f s", Double(view.frames - f0)/d, d)); lit("opening"); check(Double(view.frames - f0)/d > 50, "opens slowly") }
        }
        at(17) { [self] in
            check(!view.moving, "keeps drawing while open and still"); print("open: \(view.headline), top app \(Energy.shared.apps().first.map { NSRunningApplication(processIdentifier: $0.pid)?.localizedName ?? "a helper" } ?? "none yet")")
            send(.leftMouseDown, CGPoint(x: 737, y: 309)); send(.leftMouseUp, CGPoint(x: 737, y: 309)); check(view.mode == .custom, "customise does not open"); view.clickedAway(); check(view.mode == .idle, "clicking away does not close it")
        }
        at(19) { [self] in
            let t = view.tip; send(.leftMouseDown, t); for i in 1...10 { send(.leftMouseDragged, CGPoint(x: t.x, y: t.y + CGFloat(i)*13)) }
            at(0.3) { [self] in let m = view.pulled; check(m > 0, "tail does not pull"); send(.leftMouseUp, view.mouse); check(view.focus?.total == Double(m)*60, "no timer after \(m)"); print("timer: \(m) minutes") }
        }
        at(22) { [self] in a = Usage.now(); f0 = view.frames }
        at(29) { [self] in
            let b = Usage.now(), d = b.time - a.time; print(String(format: "timer running: %.1f frames/s, CPU %.2f%%, %.1f mW", Double(view.frames - f0)/d, (b.cpu - a.cpu)/d*100, (b.joules - a.joules)/d*1000))
            view.finish(NotchView.Focus(total: 60, end: Date())); check(view.mode == .alert, "no message at the end")
        }
        at(30.5) { [self] in view.close(); let was = model.notch; model.notch = false; at(0.5) { [self] in check(!p.isVisible && !view.moving, "does not hide"); model.notch = was; at(0.5) { check(p.isVisible, "does not come back"); print("Notch, live: \(n) checks, \(bad) failed"); exit(bad == 0 ? 0 : 1) } } }
    }
}
