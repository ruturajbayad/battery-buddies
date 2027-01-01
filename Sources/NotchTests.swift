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
    // palms: too big from the start, growing while it moves, slowly shifting, lying in the corner, or coming down while typing
    func hand(from: CGFloat = 30, to: CGFloat = 60, over s: Double = 0.5, x: CGFloat = 121, big: (Double) -> (CGFloat, CGFloat) = { _ in (8, 7.5) }, keyAt: Double = 9) -> [EdgeSlide.Event] {
        var e = EdgeSlide(), out: [EdgeSlide.Event] = []; let n = Int(s*100); for i in 0...n { let u = Double(i)/Double(n), b = big(u); out += e.feed([.init(id: 1, x: x, y: from + (to - from)*CGFloat(u), long: b.0, wide: b.1)], width: 125, at: 10 + u*s, typing: u > keyAt) }
        return out + e.feed([], width: 125, at: 10.1 + s)
    }
    for (w, e) in [("a palm", hand { _ in (22, 14) }), ("a long, thin palm at the edge", hand { _ in (18, 8) }), ("a palm coming down", hand { u in u < 0.1 ? (7, 7) : (20, 12) }), ("a hand shifting slowly", hand(to: 40, over: 3)), ("a hand that rested first", hand(to: 60, over: 9)), ("a hand in the corner", hand(from: 4, to: 40)), ("a small twitch", hand(to: 34, over: 0.2))] { check(e.isEmpty, "changes something by mistake: \(w) \(e.prefix(3))") }
    for (w, e) in [("a palm that shows late", hand { u in u < 0.5 ? (9, 8) : (20, 12) }), ("typing during a slide", hand(keyAt: 0.6))] { check(e.first == .begin(.right) && Array(e.suffix(2)) == [.undo, .end], "\(w) is not taken back") }
    for (w, e) in [("a flat thumb", hand { _ in (13.1, 8.2) }), ("a calm slide", hand(to: 60, over: 2)), ("a quick flick", hand(over: 0.15)), ("a slide on the left", hand(x: 4))] { check({ if case .begin = e.first { return e.last == .end && !e.contains(.undo) }; return false }(), "a real finger is ignored: \(w)") }
    do { let e = hand(to: 65, over: 4) { u in u > 0.9 ? (20, 12) : (8, 7.5) }; check(!e.contains(.undo) && e.last == .end, "a long slide is taken back at the end") }
    // sixteen clicks over the whole range, none from a trembling finger, a stronger one at each end
    var s16 = Steps(0), ticks = 0, tops = 0; for _ in 0..<2100 { switch s16.move(0.0005) { case .step?: ticks += 1; case .limit?: tops += 1; default: break } }; check(ticks >= 15 && ticks <= 16 && tops == 1 && s16.value == 1, "clicks \(ticks), ends \(tops)")
    var shaky = Steps(0.5), chatter = 0; for i in 0..<400 { if shaky.move(i % 2 == 0 ? 0.006 : -0.006) != nil { chatter += 1 } }; check(chatter == 0, "a resting finger clicks \(chatter) times"); var dim = Steps(0.2, least: 0.03); _ = dim.move(-1); check(dim.value == 0.03, "screen can go black")
    // the whole way through with a stand-in volume, so nothing on this Mac changes
    let ed = Edges(); var vol: CGFloat = 0.4; ed.read = { $0 == .volume ? vol : nil }; ed.write = { _, x in DispatchQueue.main.async { vol = x } }; ed.show = { v.show($0, $1) }
    ed.take(.begin(.right)); for _ in 0..<20 { ed.take(.move(0.01)); wait(0.01) }; ed.take(.end); wait(0.2); check(abs(vol - 0.6) < 0.01, "volume ended at \(vol)")
    ed.take(.begin(.right)); ed.take(.move(0.2)); wait(0.1); check(abs(vol - 0.8) < 0.01, "does not follow"); ed.take(.undo); ed.take(.end); wait(0.2); check(abs(vol - 0.6) < 0.01, "a palm is not taken back: \(vol)")
    ed.take(.begin(.left)); ed.take(.move(0.2)); ed.take(.end); check(abs(vol - 0.6) < 0.01, "changes the wrong thing")
    // the pointer is held from the first small move until the finger lifts, and never for other touches
    func holds(_ to: CGPoint, second: Bool = false) -> [Bool] { var e = EdgeSlide(), h: [Bool] = []; for i in 0...50 { let u = CGFloat(i)/50; var f = [EdgeSlide.Finger(id: 1, x: 121 + (to.x - 121)*u, y: 20 + (to.y - 20)*u)]; if second, i > 25 { f.append(.init(id: 2, x: 60, y: 40)) }; _ = e.feed(f, width: 125); h.append(e.holding) }; _ = e.feed([], width: 125); h.append(e.holding); return h }
    let h1 = holds(CGPoint(x: 121, y: 60)); check(h1[..<50].firstIndex(of: true)! <= 2 && !h1.last! && h1[2...50].allSatisfy { $0 }, "pointer held late or let go early"); check(!holds(CGPoint(x: 80, y: 24)).contains(true), "holds the pointer when moving sideways"); check(holds(CGPoint(x: 121, y: 60), second: true)[30...].allSatisfy { !$0 }, "holds the pointer with two fingers")
    check(v.mode == .level && abs(v.level.value - 0.6) < 0.01, "level not shown"); run(0.6); save("volume"); v.show(.volume, 0); run(0.5); save("muted"); v.show(.volume, 1); run(0.5); save("loudest"); v.show(.brightness, 0.72); run(0.5); save("brightness")
    v.say(.init(title: "Later", text: "", mood: .open), for: 5); check(v.mode == .level, "a message interrupts"); run(1.4); check(v.mode == .idle, "level stays: \(v.mode)"); wait(0.8); check(v.mode == .alert, "message lost"); v.close(); run(2)
    v.pointer(CGPoint(x: 450, y: 100)); v.go(.open); run(0.5); v.show(.volume, 0.5); check(v.mode == .open, "closes what you are using"); v.pointer(CGPoint(x: -500, y: 400)); run(2); wait(0.5); var more = 0.0; while more < 5, !v.step(1/120, t) { t += 1/120; more += 1/120 }; check(more < 0.6, "does not come to rest after a level")
    // the open notch
    let hour = Calendar.current.dateInterval(of: .hour, for: now)!.start
    v.meeting = .init(name: "Design review", start: hour.addingTimeInterval(2*3600), end: now.addingTimeInterval(200*60), link: nil); v.hog = .init(pid: 0, name: "Google Chrome", watts: 4, minutes: 48); v.canAsk = false
    v.pointer(CGPoint(x: 450, y: 30)); v.go(.open); run(1.5); save("open"); check(v.headline.1.contains("short of"), v.headline.1); v.pointer(CGPoint(x: 250, y: 309)); save("over")
    _ = v.accessibilityChildren()!.compactMap { $0 as? NSAccessibilityElement }.first { $0.accessibilityLabel() == "How this time is worked out" }?.accessibilityPerformPress(); run(1); check(v.mode == .about, "the i does nothing"); save("about"); v.go(.open); run(1)
    var cleans = 0; let wasClean = v.onClean; v.onClean = { cleans += 1 }; v.pointer(CGPoint(x: 450 + 239, y: 309)); run(0.3); save("clean-button")
    v.accessibilityChildren()!.compactMap { $0 as? NSAccessibilityElement }.filter { $0.accessibilityLabel() == "Clean your keyboard" }.forEach { _ = $0.accessibilityPerformPress() }; check(cleans == 1, "clean button does nothing"); v.onClean = wasClean
    check(Cleaner.why.contains(Cleaner.permission), "permission not named"); for s in [Cleaner.ask, "A password box is open. Close it and try again.", Cleaner.again] { check(Art.wide(s, 17, .medium) <= 440, "cut off: \(s)") }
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
    // music: a line of its own, only while there is a song
    typealias M = Music; func info(_ s: String, _ t: String = "Midnight City", _ a: String = "M83") -> [AnyHashable: Any] { ["Player State": s, "Name": t, "Artist": a] }
    check(M.read(info("Playing"), .spotify) == .init(title: "Midnight City", artist: "M83", playing: true, app: .spotify), "song not read"); check(M.read(info("Paused"), .music)?.playing == false, "pause not read")
    check(M.read(info("Stopped"), .music) == nil && M.read([:], .spotify) == nil && M.read(["Player State": 3], .spotify) == nil, "shows a song when stopped"); check(M.read(info("Playing", "  ", ""), .music)?.title == "Music", "empty name"); check(M.read(info("Playing", "A\nB"), .music)?.title == "A B", "name on two lines")
    let sp = M.read(info("Playing"), .spotify), am = M.read(info("Playing", "Other"), .music), quiet = M.read(info("Paused", "Other"), .music)
    check(M.after(sp, am, .music) == am && M.after(sp, quiet, .music) == sp && M.after(sp, nil, .music) == sp && M.after(sp, nil, .spotify) == nil && M.after(nil, quiet, .music) == quiet, "two players get mixed up")
    v.look = NotchLook(); v.battery = BatteryState(level: 85, minutes: 280); v.canAsk = false; v.hog = .init(pid: 0, name: "Safari", watts: 4, minutes: 12); v.pointer(CGPoint(x: 450, y: 200)); v.go(.open); run(1.5); func kid(_ s: String) -> NSAccessibilityElement? { v.accessibilityChildren()!.compactMap { $0 as? NSAccessibilityElement }.first { $0.accessibilityLabel() == s } }
    func deep() -> Bool { v.owns(CGPoint(x: 450, y: 420)) }
    check(kid("Pause") == nil && !deep(), "music line without music"); v.song = sp; run(1.5); check(deep(), "no room for the song"); save("music"); var pressed: [M.Button] = []; v.onMusic = { pressed.append($0) }
    for s in ["Previous song", "Pause", "Next song"] { check(kid(s) != nil, "no button: \(s)"); _ = kid(s)?.accessibilityPerformPress() }; check(pressed == [.back, .play, .next], "wrong buttons: \(pressed)")
    v.pointer(CGPoint(x: 450 + 239, y: 382)); run(0.3); save("music-over"); v.pointer(CGPoint(x: 450, y: 200)); v.song = quiet; run(0.5); check(kid("Play") != nil, "no play button when paused"); save("music-paused")
    v.song = .init(title: "Everything in Its Right Place (Live at the Royal Albert Hall, 2024 Remaster, Extended)", artist: "An Orchestra With a Remarkably Long Name, and Friends From Every Corner of the World", playing: true, app: .spotify); v.focus = .init(total: 1500, end: Date().addingTimeInterval(900)); run(1); save("music-long"); v.focus = nil
    v.song = .init(title: "夜に駆ける 🎧", artist: "", playing: true, app: .music); run(0.5); save("music-no-artist"); v.go(.custom); run(1); v.go(.open); run(1); check(deep() && kid("Pause") != nil, "song lost after Customise")
    // the lights: colours from the cover, on only while music can be heard, still when asked
    do {
        func tone(_ w: Int, _ h: Int, _ a: Int, _ b: Int) -> CGImage? { M.small(made(w, h, a, b)) }
        func hues(_ i: CGImage?) -> [CGFloat] { Tint.colours(i).map { Tint.hsv($0).h } }
        func near(_ h: CGFloat, _ g: CGFloat) -> Bool { let d = abs(h - g).truncatingRemainder(dividingBy: 360); return min(d, 360 - d) < 24 }
        let two = hues(tone(400, 400, 0x7a3cff, 0xffb03a)); check(two.count == 3 && two.contains { near($0, 259) } && two.contains { near($0, 36) }, "colours are not the cover's: \(two)")
        check(near(hues(tone(300, 300, 0xd01818, 0x991010))[0], 0), "red cover"); for i in [tone(300, 300, 0x000000, 0x111111), tone(300, 300, 0xffffff, 0xdddddd)] { let c = Tint.colours(i); check(c.count == 3 && c.allSatisfy { Tint.hsv($0).s < 0.35 && Tint.hsv($0).v > 0.85 }, "grey cover gets a loud light") }
        for i in [tone(300, 300, 0x101a08, 0x24400f), tone(300, 300, 0x000050, 0x000020), nil] { check(Tint.colours(i).count == 3 && Tint.colours(i).allSatisfy { max($0.r, $0.g, $0.b) > 0.8 }, "light too dark to see") }
        let info2: [AnyHashable: Any] = ["Player State": "Playing", "Name": "Midnight City", "Artist": "M83", "Duration": 200_000, "Playback Position": 50.0]
        let long = M.read(info2, .spotify)!; check(long.length == 200 && abs(long.done(long.at) - 0.25) < 0.001 && abs(long.done(long.at + 50) - 0.5) < 0.001 && long.done(long.at + 999) == 1, "progress"); check(sp!.done(5) == 0, "progress without a length")
        v.focus = nil; v.pointer(CGPoint(x: -500, y: 400)); v.song = nil; v.cover = nil; v.go(.idle); run(1); check(!v.wearing && !v.flowing, "lights without music"); save("lights-none")
        for (n, i) in [("violet", tone(400, 400, 0x7a3cff, 0xffb03a)), ("teal", tone(400, 400, 0x0fb59a, 0x2457d6)), ("red", tone(400, 400, 0xd01818, 0x991010)), ("grey", tone(400, 400, 0x111111, 0xcccccc)), ("plain", nil)] as [(String, CGImage?)] {
            v.song = long; v.cover = i; v.go(.idle); run(1.2); check(v.wearing && v.flowing && v.mood == .happy, "no lights: \(n)"); check(!deep(), "lights block clicks"); save("lights-\(n)-shut")
            v.pointer(CGPoint(x: 450, y: 20)); run(0.6); check(v.mode == .music, "hover opens \(v.mode)"); run(1); check(kid("Pause") != nil && kid("Next song") != nil || kid("Next") != nil, "no buttons"); save("lights-\(n)-open"); v.pointer(CGPoint(x: -500, y: 400)); run(1.5)
        }
        v.pointer(CGPoint(x: 450, y: 20)); run(1.5); v.frugal = true; v.drawAll(); check(v.wearing && !v.flowing, "moves in Battery Saver"); v.frugal = false; v.calm = true; v.drawAll(); check(v.wearing && !v.flowing, "moves with less motion chosen"); v.calm = false; v.drawAll(); check(v.flowing, "does not start again")
        v.song = quiet; run(0.6); check(!v.wearing && !v.flowing && v.mode == .music, "lights while paused"); save("lights-paused"); v.song = long; run(0.6); check(v.wearing, "lights stay off"); v.go(.open); run(1); check(v.wearing, "battery page loses the lights"); save("lights-battery"); v.go(.music); run(0.5); v.song = nil; run(1); check(v.mode == .open && !v.wearing, "stuck on an empty page"); v.cover = nil; v.song = sp; v.pointer(CGPoint(x: 450, y: 200)); v.go(.open); run(1)
    }
    // quick: opens and closes well under half a second after the pointer comes and goes, and the play button changes at once
    do {
        v.pointer(CGPoint(x: -500, y: 400)); v.go(.idle); v.song = sp; run(1.5); let low = v.tall
        func until(_ f: () -> Bool) -> Double { var n = 0; while !f(), n < 360 { n += 1; t += 1/120; v.step(1/120, t) }; return Double(n)/120 }
        run(1); v.pointer(CGPoint(x: 450, y: 20)); let o = until { v.tall > low + (244 - low)*0.95 }; run(0.5); v.pointer(CGPoint(x: -500, y: 400)); let c = until { v.tall < low + (244 - low)*0.05 }; run(0.6)
        var top: CGFloat = 0; v.pointer(CGPoint(x: 450, y: 20)); _ = until { top = max(top, v.tall); return false }; let d0 = CACurrentMediaTime(); for _ in 0..<20 { v.draw(.music) }; let d = (CACurrentMediaTime() - d0)*50
        print(String(format: "opens in %.2f s, closes in %.2f s, goes %.1f too far, draws in %.1f ms", o, c, top - 244, d)); check(o < 0.45 && c < 0.55, "slow"); check(top - 244 < 6, "wobbles")
        let m = M(); m.take(info("Playing").merging(["Duration": 200_000, "Playback Position": 50.0]) { $1 }, .spotify); m.flip(); check(m.song?.playing == false && abs((m.song?.reached ?? 0) - 50) < 0.5, "pause waits for the player"); m.flip(); check(m.song?.playing == true, "play waits for the player")
        v.pointer(CGPoint(x: 450, y: 200)); v.go(.open); run(1)
    }
    // a quick move down while it is still opening doesn't close it
    v.pointer(CGPoint(x: -500, y: 400)); v.go(.idle); run(1); v.pointer(CGPoint(x: 450, y: 20)); run(0.08); v.pointer(CGPoint(x: 450, y: 225)); run(1); check(v.mode == .music, "closes while opening: \(v.mode)"); v.pointer(CGPoint(x: 450, y: 300)); run(0.6); check(v.mode == .idle, "stays open")
    // on a long song it stops nodding, and nods again when you come near
    v.pointer(CGPoint(x: -500, y: 400)); v.go(.idle); v.song = quiet; run(1); v.song = sp; run(0.2); check(v.nodding, "no nod at the start"); check(!v.calmDown(), "stops too soon"); run(8.2); check(v.calmDown() && !v.flowing && v.wearing, "moves all day on battery"); do { let b = v.battery; v.battery.plugged = true; v.drawAll(); check(v.flowing && !v.nodding, "bars stop when plugged in"); v.battery = b; v.drawAll(); check(!v.flowing, "goes on after unplugging") }; v.pointer(CGPoint(x: 450, y: 70)); check(v.nodding, "ignores you"); v.pointer(CGPoint(x: 450, y: 200)); v.go(.open); run(1)
    // covers: from Spotify's own servers only, and only for its songs
    check(M.page("spotify:track:4cOdK2wGLETKBW3PvgPWqT")?.absoluteString == "https://open.spotify.com/oembed?url=spotify:track:4cOdK2wGLETKBW3PvgPWqT", "cover page"); for i in ["", "spotify:local:a:b:1", "spotify:ad:1", "spotify:track:a&b=c", "spotify:track:../x", "https://evil.com"] { check(M.page(i) == nil, "asks about \(i)") }
    func pic(_ u: String) -> URL? { M.picture(try! JSONSerialization.data(withJSONObject: ["thumbnail_url": u])) }
    check(pic("https://image-cdn-ak.spotifycdn.com/image/a") != nil && pic("https://i.scdn.co/image/a") != nil, "cover address"); for u in ["http://i.scdn.co/a", "https://evil.com/i.scdn.co", "https://i.scdn.co.evil.com/a", "https://evilscdn.co/a", "https://x@i.scdn.co/a", "file:///etc/hosts"] { check(pic(u) == nil, "takes a picture from \(u)") }; check(M.picture(Data("no".utf8)) == nil && M.small(Data("no".utf8)) == nil && M.small(Data()) == nil, "reads nonsense")
    func made(_ w: Int, _ h: Int, _ a: Int, _ b: Int) -> Data { let i = Art.image(CGSize(width: w, height: h), scale: 1) { c in c.R(0, 0, CGFloat(w), CGFloat(h), 0, Art.rgb(a)); c.O(CGFloat(w)/2, CGFloat(h)/2, CGFloat(min(w, h))*0.3, Art.rgb(b)) }!; return NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])! }
    let big = M.small(made(2000, 2000, 0x7a3cff, 0xffb03a)); check(big?.width == 160, "big cover kept big"); v.song = sp; v.cover = big; run(0.5); check(v.spinning, "cover stops the record"); save("cover"); v.cover = M.small(made(600, 300, 0x000000, 0x111111)); save("cover-black-wide"); v.cover = big; v.song = M.read(info("Paused"), .spotify); run(0.6); wait(0.5); check(!v.spinning && !v.armDown, "turns while paused"); save("cover-paused"); v.song = sp; check(v.spinning && v.armDown, "does not start again"); v.calm = true; v.drawAll(); check(!v.spinning, "turns with less motion chosen"); v.calm = false; v.drawAll(); v.cover = nil
    v.song = nil; run(1.5); check(!deep() && kid("Pause") == nil, "line stays without a song"); v.song = sp; v.pointer(CGPoint(x: -500, y: 400)); check(v.spinning && v.armDown, "record stands still"); v.go(.idle); check(!v.spinning, "record turns while closed")
    // the tail needs a few seconds to hang still; a song must not make that any longer
    func settle() -> Double { v.go(.open); v.pointer(CGPoint(x: 450, y: 200)); run(1); v.pointer(CGPoint(x: -500, y: 400)); v.go(.idle); var s = 0.0; while s < 20, !v.step(1/120, t) { t += 1/120; s += 1/120 }; return s }
    let withSong = settle(); v.song = nil; let without = settle(); v.song = sp; print(String(format: "comes to rest after %.1f s with a song, %.1f s without", withSong, without)); check(withSong < 20 && withSong < without + 1.5, "music keeps the notch moving"); check(!deep(), "blocks clicks when closed"); save("music-closed"); v.song = nil; v.hog = nil; v.battery = BatteryState(level: 68, minutes: 100); run(1)
    // real covers. The second song is chosen while the first cover is still on its way, and must win
    do { let m = M(), id = ["spotify:track:4cOdK2wGLETKBW3PvgPWqT", "spotify:track:0VjIjW4GlUZAMYd2vXMi3b"]; var seen = 0; m.changed = { if m.cover != nil { seen += 1 } }
        func one(_ i: Int, _ s: String = "Playing") -> [AnyHashable: Any] { info(s, "Song \(i)").merging(["Track ID": id[i]]) { $1 } }
        func same(_ a: CGImage?, _ b: CGImage?) -> Bool { a?.dataProvider?.data as Data? == b?.dataProvider?.data as Data? }
        func until(_ f: () -> Bool) { for _ in 0..<60 where !f() { wait(0.1) } }
        m.take(one(0), .spotify); m.wantCover(); until { m.cover != nil }; let first = m.cover
        if first == nil { print("no internet, so real covers were not tested") } else {
            m.take(one(0, "Paused"), .spotify); check(m.cover != nil, "pausing loses the cover"); m.take(one(1), .spotify); check(m.cover == nil, "old cover on a new song"); m.wantCover(); until { m.cover != nil }; let second = m.cover; check(second != nil && !same(first, second), "second cover")
            m.take(one(0), .spotify); m.wantCover(); m.take(one(1), .spotify); m.wantCover(); seen = 0; wait(2.5); check(same(m.cover, second) && seen == 1, "a skipped song's cover shows up"); v.pointer(CGPoint(x: 450, y: 200)); v.go(.open); v.song = m.song; v.cover = m.cover; run(1.5); save("cover-real"); v.pointer(CGPoint(x: -500, y: 400)); v.go(.idle); v.song = nil; v.cover = nil; run(1)
        } }
    // a cover that fails at first is asked for again, but not for ever
    do { let m = M(); var n = 0; let bad = URL(string: "http://127.0.0.1:9/")!; m.page = { n += 1; return n < 3 ? bad : M.page($0) }; m.changed = { m.wantCover() }
        m.take(info("Playing").merging(["Track ID": "spotify:track:0VjIjW4GlUZAMYd2vXMi3b"]) { $1 }, .spotify); for _ in 0..<170 where m.cover == nil { wait(0.1) }; check(n >= 3, "gives up after \(n)"); if m.cover == nil { print("no internet, so the second try was not seen to work") }
        let z = M(); var k = 0; z.page = { _ in k += 1; return bad }; z.changed = { z.wantCover() }; z.take(info("Playing").merging(["Track ID": "spotify:track:0VjIjW4GlUZAMYd2vXMi3b"]) { $1 }, .spotify); wait(11); check(k == 4, "asked \(k) times") }
    // the announcement itself, sent the way the players send it. With no player open, a button must not start one
    let open = NSWorkspace.shared.runningApplications.contains { M.App(rawValue: $0.bundleIdentifier ?? "") != nil }
    if open { print("a music app is open, so announcements were not tested") } else {
        M.shared.start(); wait(0.3); DistributedNotificationCenter.default().postNotificationName(.init("com.spotify.client.PlaybackStateChanged"), object: "com.spotify.client", userInfo: info("Playing"), deliverImmediately: true); wait(0.6)
        check(M.shared.song == sp, "announcement not heard: \(String(describing: M.shared.song))"); M.shared.press(.play); wait(0.6); check(M.shared.song == nil, "keeps the song of a closed player"); M.shared.stop()
        check(!NSWorkspace.shared.runningApplications.contains { M.App(rawValue: $0.bundleIdentifier ?? "") != nil }, "a button started a music app")
    }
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
