import AppKit
import Combine

/// What you can change about the notch.
struct NotchLook: Equatable {
    static let colours = [("White", 0xf1eee8), ("Sage", 0xb9c7b0), ("Mist", 0xaebfd0), ("Clay", 0xd8b4a6)]
    enum Right: String, CaseIterable { case left = "Time left", percent = "Percent", meter = "Meter", none = "Nothing" }
    var eyes = Eyes.pill, colour = 0, right = Right.left, tail = true, hover = true, full = true
    init() {}
    init(_ d: UserDefaults) {
        eyes = Eyes(rawValue: d.string(forKey: "notchEyes") ?? "") ?? .pill; let c = d.integer(forKey: "notchColour"); colour = NotchLook.colours.indices.contains(c) ? c : 0
        right = Right(rawValue: d.string(forKey: "notchRight") ?? "") ?? .left; tail = d.object(forKey: "notchTail") as? Bool ?? true; hover = d.object(forKey: "notchHover") as? Bool ?? true; full = !d.bool(forKey: "notchHides")
    }
    func save(_ d: UserDefaults) { d.set(eyes.rawValue, forKey: "notchEyes"); d.set(colour, forKey: "notchColour"); d.set(right.rawValue, forKey: "notchRight"); d.set(tail, forKey: "notchTail"); d.set(hover, forKey: "notchHover"); d.set(!full, forKey: "notchHides") }
}

/// The notch itself: a shape that grows, two eyes, a tail and the files it holds.
/// Everything moves on springs. When they come to rest nothing is drawn at all, so a quiet notch costs next to nothing.
final class NotchView: NSView, NSDraggingSource {
    enum Mode: CaseIterable { case idle, alert, open, about, custom, drop, level, music }
    enum Mood { case open, side, wide, half, focus, happy, sleep }
    struct Note { var title: String, text: String, mood: Mood, button: String? = nil, act: () -> Void = {} }
    struct Zone { var id: String, name: String, box: CGRect, on: Bool? = nil, act: () -> Void }
    struct Focus: Equatable { var total: Double, end: Date; var left: Double { max(0, end.timeIntervalSinceNow) } }

    /// Points per design unit, and the size of the drawing area in units.
    static let K: CGFloat = 0.72, W: CGFloat = 900, H: CGFloat = 470, C: CGFloat = 450, STEP: CGFloat = 22, REST: CGFloat = 44
    private let K = NotchView.K, C = NotchView.C, STEP = NotchView.STEP, REST = NotchView.REST
    /// Size of the real notch in units.
    var hole = CGSize(width: 257, height: 44.4) { didSet { if hole != oldValue { place(); wake() } } }

    let store: UserDefaults
    var look: NotchLook { didSet { if look != oldValue { look.save(store); blink(); place(); drawAll(); wake(); if look.full != oldValue.full { onFull() } } } }
    var battery = BatteryState(), saver = false, saverBusy = false, awake = false, hog: Energy.Hog?, meeting: Day.Meeting?, canAsk = false
    var focus: Focus? { didSet { store.set(focus?.end, forKey: "notchFocusEnd"); store.set(focus?.total, forKey: "notchFocusTotal"); place(); pulse() } }
    /// The song playing, on a line of its own that is only there when there is one.
    var song: Music.Song? { didSet { guard song != oldValue else { return }; if song?.playing != oldValue?.playing { stir = now(); blink() }; if playing, song?.playing != oldValue?.playing || song?.key != oldValue?.key { dance() }; if song == nil { tint = Tint.plain; if mode == .music { go(.open) } }; place(); drawAll(); wake() } }
    var cover: CGImage? { didSet { if cover !== oldValue { if cover != nil || song == nil { tint = Tint.colours(cover) }; drawAll(); wake() } } }
    private(set) var tint = Tint.plain
    /// Music that can be heard now. The notch wears its headphones.
    var playing: Bool { song?.playing == true }
    private var home: Mode { playing ? .music : .open }
    /// What the buttons do. Set by the controller; tests put their own here.
    var onQuit: () -> Void = {}, onSaver: () -> Void = {}, onAwake: () -> Void = {}, onAskDay: () -> Void = {}, onOpen: () -> Void = {}, onDone: () -> Void = {}, onHide: () -> Void = {}, onFull: () -> Void = {}, onTouch: (Bool) -> Void = { _ in }, onLevel: (Bool) -> Void = { _ in }, onClean: () -> Void = {}, onMusic: (Music.Button) -> Void = { _ in }
    /// Fewer little movements, for battery and for people who prefer that.
    var calm = false, frugal = false
    let pocket: Pocket

    private(set) var mode = Mode.idle, note: Note?, waiting: Note?
    private let root = CALayer(), body = CAShapeLayer(), inside = CALayer(), hole2 = CAShapeLayer(), tailLayer = CAShapeLayer(), rule = CALayer(), papers = CALayer(), eyeLayers = [CAShapeLayer(), CAShapeLayer()], pupils = [CAShapeLayer(), CAShapeLayer()]
    private var pages: [Mode: CALayer] = [:], zones: [Zone] = [], over: String?, down: String?

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    init(_ store: UserDefaults) {
        self.store = store; look = NotchLook(store); pocket = Pocket(store)
        super.init(frame: CGRect(x: 0, y: 0, width: NotchView.W*NotchView.K, height: NotchView.H*NotchView.K))
        wantsLayer = true
        let box = CGRect(x: 0, y: 0, width: NotchView.W, height: NotchView.H)
        root.anchorPoint = .zero; root.bounds = box; root.setAffineTransform(CGAffineTransform(scaleX: K, y: K)); layer?.addSublayer(root)
        tailLayer.fillColor = nil; tailLayer.strokeColor = Art.ink; tailLayer.lineWidth = 12; tailLayer.lineCap = .round; tailLayer.lineJoin = .round
        body.fillColor = Art.ink; body.shadowColor = Art.ink; body.shadowRadius = 20; body.shadowOffset = CGSize(width: 0, height: 14); body.shadowOpacity = 0
        for l in [tailLayer, rule, papers, body, inside] as [CALayer] { l.anchorPoint = .zero; l.bounds = box; root.addSublayer(l) }
        for m in Mode.allCases { let p = CALayer(); p.anchorPoint = .zero; p.bounds = box; p.opacity = m == .idle ? 1 : 0; inside.addSublayer(p); pages[m] = p }
        dress()
        for s in pocket.sheets { papers.addSublayer(s.layer) }
        registerForDraggedTypes([.fileURL] + NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) })
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect], owner: self))
        setAccessibilityRole(.group); setAccessibilityLabel("Notch")
        if let e = store.object(forKey: "notchFocusEnd") as? Date, e > Date() { focus = Focus(total: max(60, store.double(forKey: "notchFocusTotal")), end: e) }
        for i in rope.indices { rope[i] = Dot(x: C + 104, y: 30 + CGFloat(i)*3) }
        place(); for s in body2 + eyes2 { s.jump() }; drawAll()
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: words
    private static let twelve = (DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "a").contains("a")
    static func clock(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d), h = c.hour!
        return String(format: twelve ? "%d:%02d" : "%02d:%02d", twelve ? (h + 11) % 12 + 1 : h, c.minute!)
    }
    static func span(_ m: Int) -> String { m < 60 ? "\(m) min" : "\(m/60) h" + (m % 60 > 0 ? " \(m % 60) min" : "") }
    private var low: Bool { battery.level <= 20 && !battery.plugged }
    private var runOut: Date? { battery.charging || battery.plugged ? nil : battery.minutes.map { Date().addingTimeInterval(Double($0)*60) } }
    private func short(_ s: String) -> String { Art.fit(s, 210, 17, .medium, end: true) }
    /// The two lines at the top of the open notch.
    var headline: (String, String) {
        let l = battery.level
        if battery.plugged {
            if l >= 100 { return ("Fully charged", "Plugged in") }
            if battery.charging { return (battery.minutes.map { "Full at " + NotchView.clock(Date().addingTimeInterval(Double($0)*60)) } ?? "Charging", "Plugged in, \(l)%") }
            return ("Plugged in", "Not charging right now")
        }
        guard let end = runOut else { return ("\(l)% left", "Working out how long that lasts") }
        let t = "You’ll last until about " + NotchView.clock(Forecast.about(end))
        guard let m = meeting else { return (t, hog.map { "\(short($0.short)) is using the most" } ?? "At the rate you’re using it now") }
        if end >= m.end { return (t, "Long enough for \(short(m.name))") }
        if end <= m.start { return (t, "Out before \(short(m.name)) starts") }
        return (t, "About \(NotchView.span(Forecast.about(max(1, Int((m.end.timeIntervalSince(end)/60).rounded()))))) short of \(short(m.name))")
    }

    // MARK: pages
    private func button(_ c: CGContext, _ id: String, _ s: String, _ x: CGFloat, _ y: CGFloat, main: Bool, on: Bool? = nil, _ act: @escaping () -> Void) -> CGFloat {
        let w = Art.wide(s) + 36; zones.append(Zone(id: id, name: s, box: CGRect(x: x, y: y, width: w, height: 38), on: on, act: act))
        c.R(x, y, w, 38, 19, main ? (over == id ? Art.rgb(0xffffff) : Art.warm) : over == id ? Art.keyOver : Art.key); c.T(s, x + w/2, y + 24.5, 16, .semibold, main ? Art.ink : Art.warm, .middle); return w
    }
    private func paint(_ m: Mode, _ c: CGContext) {
        let lvl = battery.level, warnColour = low ? Art.amber : Art.warm
        switch m {
        case .music: player(c)
        case .idle:
            let x = C + hole.width/2 + 62, y = hole.height/2 + 6
            if beats { return }
            if let f = focus { let s = Int(f.left.rounded(.up)); c.T(String(format: "%d:%02d", s/60, s % 60), x, y, 17, .semibold, Art.warm, .right); return }
            switch look.right {
            case .left: c.T(battery.plugged ? (lvl >= 100 ? "Full" : "\(lvl)%") : battery.minutes.map { Forecast.about($0) }.map { $0 < 60 ? "\($0) min" : "\($0/60)h " + String(format: "%02d", $0 % 60) } ?? "\(lvl)%", x, y, 17, .semibold, warnColour, .right)
            case .percent: c.T("\(lvl)%", x, y, 17, .semibold, warnColour, .right)
            case .meter: for i in 0...10 { let X = x - 52 + CGFloat(i)*5.2; c.L(X, y - 13, X, y + 1, i*10 <= lvl ? warnColour : Art.rail, 2) }
            case .none: break
            }
        case .alert:
            guard let n = note else { return }
            let x = C - 148; c.T(Art.fit(n.title, 440, 22, .semibold, end: true), x, 98, 22, .semibold); c.T(Art.fit(n.text, 440, 17, .medium, end: true), x, 126, 17, .medium, Art.dim)
            if let b = n.button {
                let w = button(c, "yes", Art.fit(b, 260, 16, .semibold, end: true), x, 146, main: true, n.act), box = CGRect(x: x + w + 6, y: 146, width: Art.wide("Not now") + 32, height: 38)
                zones.append(Zone(id: "no", name: "Not now", box: box) { [weak self] in self?.close() }); c.T("Not now", box.minX + 16, 170.5, 16, .semibold, over == "no" ? Art.warm : Art.dim)
            }
        case .open: day(c)
        case .about: about(c)
        case .custom: customise(c)
        case .level: meter(c)
        case .drop:
            let full = pocket.sheets.count >= Pocket.most
            c.T(full ? "My pocket is full" : "Drop it in", C - 46, 86, 22, .semibold); c.T(full ? "Take something out first." : "I’ll hold on to it.", C - 46, 110, 16, .medium, Art.dim)
        }
    }
    private func day(_ c: CGContext) {
        let today = Date(), s = Calendar.current.dateInterval(of: .hour, for: today)!.start, x0 = C - 302, y: CGFloat = 218
        let X = { (d: Date) in x0 + CGFloat(min(6, max(0, d.timeIntervalSince(s)/3600)))*(604/6) }, last = s.addingTimeInterval(6*3600)
        let (a, b) = headline; c.T(a, C - 214, 96, 30, .semibold); c.T(over == "clean" ? "Clean your keyboard: the keys are ignored for a minute" : b, C - 214, 125, 17, .medium, over == "clean" ? Art.warm : Art.dim); c.T("\(battery.level)%", C + 306, 96, 30, .semibold, low ? Art.amber : Art.warm, .right)
        if battery.minutes != nil {
            let i = CGPoint(x: C - 214 + Art.wide(a, 30, .semibold) + 24, y: 86), on = over == "about"
            zones.append(Zone(id: "about", name: "How this time is worked out", box: CGRect(x: i.x - 17, y: i.y - 17, width: 34, height: 34)) { [weak self] in self?.go(.about) })
            c.O(i.x, i.y, 10.5, on ? Art.warm : Art.key); c.O(i.x, i.y - 4.6, 1.5, on ? Art.ink : Art.warm); c.L(i.x, i.y - 0.6, i.x, i.y + 5, on ? Art.ink : Art.warm, 2.2)
        }
        for h in 0...6 { let H = Calendar.current.component(.hour, from: s.addingTimeInterval(Double(h)*3600)); c.T("\(NotchView.twelve ? (H + 11) % 12 + 1 : H)", x0 + CGFloat(h)*604/6, y + 34, 15, .medium, Art.dim, .middle) }
        let nx = X(today), ex = battery.plugged ? x0 + 604 : runOut.map { X($0) }
        c.L(x0, y, nx, y, Art.rail, 4)
        if let e = ex { if e < x0 + 594 { c.L(e + 9, y, x0 + 604, y, Art.rgb(0x4f4c51), 4, dots: true) }; c.L(nx, y, max(nx, e), y, Art.warm, 4) } else { c.L(nx, y, x0 + 604, y, Art.rgb(0x4f4c51), 4, dots: true) }
        // the cat stands at the present moment, so a meeting that has started is drawn in front of it
        if let m = meeting, m.start < last, X(m.end) > nx + 60 || m.start > today {
            let a = max(m.start > today ? max(x0, X(m.start)) : x0, max(nx, x0 + 22) + 38), b = max(a + 26, X(m.end)), cut = battery.plugged || runOut.map { $0 >= m.end } ?? true ? b : max(a, min(b, ex ?? b))
            c.saveGState(); c.addPath(CGPath(roundedRect: CGRect(x: a, y: y - 44, width: b - a, height: 30), cornerWidth: 8, cornerHeight: 8, transform: nil)); c.clip()
            c.R(a, y - 44, b - a, 30, 0, Art.key); if cut < b { c.R(cut, y - 44, b - cut, 30, 0, Art.amber) }
            // the name in light where the box is dark and in dark where it is amber
            let name = b - a > 60 ? Art.fit(m.name, b - a - 24, 15, .medium, end: true) : ""
            c.saveGState(); c.clip(to: CGRect(x: a, y: y - 44, width: cut - a, height: 30)); c.T(name, a + 13, y - 24, 15); c.restoreGState()
            c.saveGState(); c.clip(to: CGRect(x: cut, y: y - 44, width: b - cut, height: 30)); c.T(name, a + 13, y - 24, 15, .medium, Art.ink); c.restoreGState(); c.restoreGState()
        } else if canAsk {
            let t = "Show my next meeting", w = Art.wide(t, 15, .medium) + 24, box = CGRect(x: C + 306 - w, y: y - 47, width: w, height: 32)
            zones.append(Zone(id: "ask", name: t, box: box) { [weak self] in self?.onAskDay() }); if over == "ask" { c.R(box.minX, box.minY, w, 32, 16, Art.key) }; c.T(t, box.midX, y - 25.5, 15, .medium, over == "ask" ? Art.warm : Art.dim, .middle)
        }
        c.cat(max(nx, x0 + 22), y - 1, 0.7)
        var x = C - 306; let put = { [self] (id: String, s: String, main: Bool, on: Bool?, act: @escaping () -> Void) in x += button(c, id, s, x, 290, main: main, on: on, act) + 10 }
        // with every button showing there is only room for the short name; the light colour already says it is on
        let tight = hog != nil && focus != nil, saverText = saverBusy ? "One moment…" : tight ? "Saver" : saver ? "Battery Saver on" : "Battery Saver", awakeText = tight ? "Screen on" : awake ? "Screen stays on" : "Keep screen on"
        if let h = hog {
            let room = 604 - 92 - [saverText, awakeText, focus == nil ? "" : "Stop timer"].filter { !$0.isEmpty }.reduce(0) { $0 + Art.wide($1) + 46 } - 36, full = "Quit \(h.short), +\(h.minutes) min"
            put("quit", Art.wide(full) <= room ? full : Art.fit("Quit \(h.short)", room, 16, .semibold, end: true), true, nil) { [weak self] in self?.onQuit() }
        }
        put("saver", saverText, saver, saver) { [weak self] in self?.onSaver() }; put("awake", awakeText, awake, awake) { [weak self] in self?.onAwake() }
        if focus != nil { put("stop", "Stop timer", false, nil) { [weak self] in self?.focus = nil; self?.draw(.open) } }
        zones.append(Zone(id: "clean", name: "Clean your keyboard", box: CGRect(x: C + 220, y: 290, width: 38, height: 38)) { [weak self] in self?.onClean() })
        let q = over == "clean" ? Art.keyOver : Art.key; c.R(C + 220, 290, 38, 38, 19, q); c.R(C + 228, 301.5, 22, 15, 3.5, Art.warm); c.R(C + 229.8, 303.3, 18.4, 11.4, 2, q)
        for i in 0..<4 { c.O(C + 233.1 + CGFloat(i)*3.95, 306.8, 1.15, Art.warm) }; c.L(C + 235, 311.4, C + 243, 311.4, Art.warm, 1.8)
        let u = C + 287, v: CGFloat = 309; zones.append(Zone(id: "custom", name: "Customise", box: CGRect(x: C + 268, y: 290, width: 38, height: 38)) { [weak self] in self?.go(.custom) })
        let k = over == "custom" ? Art.keyOver : Art.key; c.R(C + 268, 290, 38, 38, 19, k)
        for (dy, dx) in [(-5, 3), (5, -3)] as [(CGFloat, CGFloat)] { c.L(u - 8, v + dy, u + 8, v + dy); c.O(u + dx, v + dy, 4.4, Art.warm); c.O(u + dx, v + dy, 2.4, k) }
        music(c)
    }
    private func music(_ c: CGContext) {
        guard let s = song else { return }
        let y = NotchView.SPOT.y, x = C - 214, room: CGFloat = 370
        let two = !s.artist.isEmpty
        c.T(Art.fit(s.title, room, 17, .semibold, end: true), x, two ? y - 4 : y + 6, 17, .semibold); if two { c.T(Art.fit(s.artist, room, 15, .medium, end: true), x, y + 17, 15, .medium, Art.dim) }
        zones.append(Zone(id: "record", name: "Show the music", box: CGRect(x: NotchView.SPOT.x - 33, y: y - 33, width: 66, height: 66)) { [weak self] in self?.go(.music) })
        buttons(c, C + 239, y)
    }
    private func buttons(_ c: CGContext, _ mid: CGFloat, _ y: CGFloat) {
        guard let s = song else { return }
        for (i, (b, id, name)) in ([(.back, "back1", "Previous song"), (.play, "play", s.playing ? "Pause" : "Play"), (.next, "next", "Next song")] as [(Music.Button, String, String)]).enumerated() {
            let m = mid + CGFloat(i - 1)*48, main = b == .play, ink = main ? Art.ink : Art.warm
            zones.append(Zone(id: id, name: name, box: CGRect(x: m - 19, y: y - 19, width: 38, height: 38)) { [weak self] in self?.onMusic(b) })
            c.R(m - 19, y - 19, 38, 38, 19, down == id ? Art.rgb(main ? 0xb9b5ae : 0x5a575e) : main ? (over == id ? Art.rgb(0xffffff) : Art.warm) : mode == .music ? Art.rgb(0xffffff, over == id ? 0.26 : 0.15) : over == id ? Art.keyOver : Art.key)
            // rounded corners come from a line of the same colour around the triangle
            func wedge(_ a: CGFloat, _ tip: CGFloat, _ h: CGFloat) { c.setFillColor(ink); c.setStrokeColor(ink); c.setLineWidth(2.4); c.setLineJoin(.round); c.move(to: CGPoint(x: a, y: y - h)); c.addLine(to: CGPoint(x: tip, y: y)); c.addLine(to: CGPoint(x: a, y: y + h)); c.closePath(); c.drawPath(using: .fillStroke) }
            if main { if s.playing { for d in [-4, 4] as [CGFloat] { c.L(m + d, y - 5.5, m + d, y + 5.5, ink, 4) } } else { wedge(m - 3.6, m + 6.4, 6) } }
            else { let d: CGFloat = b == .next ? 1 : -1; wedge(m - 5.5*d, m + 2.5*d, 5); c.L(m + 6*d, y - 5, m + 6*d, y + 5, ink, 2.6) }
        }
    }
    // MARK: headphones and little bars, while music plays
    private let face = CALayer(), phones = CALayer(), band = CAShapeLayer(), cups = [CALayer(), CALayer()], meters = (0..<5).map { _ in CALayer() }, track = CALayer(), run = CALayer()
    private var timed: Bool { (song?.length ?? 0) > 1 }
    /// The right side shows the beat, unless something more important is there.
    private var beats: Bool { playing && focus == nil && !low && look.right != .none }
    /// For tests: how much of the way to its size it has come.
    var tall: CGFloat { nh.v }
    var wearing: Bool { phones.opacity > 0 }
    var flowing: Bool { (meters + [face]).contains { $0.animationKeys()?.isEmpty == false } }
    private func dress() {
        for l in [face] { l.anchorPoint = .zero; l.bounds = CGRect(x: 0, y: 0, width: NotchView.W, height: NotchView.H) }
        for l in eyeLayers + pupils { face.addSublayer(l) }; inside.addSublayer(face)
        let p = CGMutablePath(); p.move(to: CGPoint(x: -37, y: 2)); p.addCurve(to: CGPoint(x: 37, y: 2), control1: CGPoint(x: -37, y: -44), control2: CGPoint(x: 37, y: -44)); band.path = p; band.fillColor = nil; band.lineWidth = 6.4; band.lineCap = .round; phones.addSublayer(band)
        for (i, u) in cups.enumerated() { u.bounds = CGRect(x: 0, y: 0, width: 15, height: 28); u.cornerRadius = 7; u.position = CGPoint(x: i == 0 ? -38 : 38, y: 3); phones.addSublayer(u) }; phones.opacity = 0; face.addSublayer(phones)
        for b in meters { b.cornerRadius = 1.8; b.isHidden = true; b.backgroundColor = Art.warm; pages[.idle]!.addSublayer(b) }
        track.bounds = CGRect(x: 0, y: 0, width: 330, height: 4); track.cornerRadius = 2; track.masksToBounds = true; track.backgroundColor = Art.rgb(0xffffff, 0.2); track.position = CGPoint(x: C + 87, y: 178); run.bounds = track.bounds; run.backgroundColor = Art.warm; run.cornerRadius = 2; track.addSublayer(run); pages[.music]!.addSublayer(track)
    }
    private var painted: [Tint.RGB] = []
    /// Moving smoothly all day would cost about a tenth of a processor core. So it dances when a song starts or you come near, then rests. Plugged in, the little bars go on slowly.
    private var danceEnd = 0.0, lively = false
    func dance() { let was = now() < danceEnd; danceEnd = now() + 8; if !was { beatAlong(); rested() } }
    private func rested() { DispatchQueue.main.asyncAfter(deadline: .now() + max(0.05, danceEnd - now())) { [weak self] in guard let self else { return }; if !calmDown() { rested() } } }
    @discardableResult func calmDown() -> Bool { if now() < danceEnd { return false }; beatAlong(); return true }
    /// For tests.
    var nodding: Bool { face.animationKeys()?.isEmpty == false }
    private func beatAlong() {
        let fast = mode == .music || mode == .open || now() < danceEnd; if fast != lively { lively = fast; for l in meters + [face] { l.removeAllAnimations() } }
        let on = playing && [.idle, .open, .music].contains(mode), go = on && !calm && !frugal, big = mode == .music, c = tint
        if on, painted.count != c.count || !zip(painted, c).allSatisfy({ $0.r == $1.r && $0.g == $1.g && $0.b == $1.b }) {
            // colours melt into the next song's
            let first = painted.isEmpty; painted = c; CATransaction.begin(); CATransaction.setAnimationDuration(first || calm ? 0 : 0.35)
            band.strokeColor = Tint.colour(c[0]); for u in cups { u.backgroundColor = Tint.colour(c[0]) }; for (i, b) in meters.enumerated() { b.backgroundColor = Tint.colour(c[[0, 0, 1, 1, 2][i]]) }; CATransaction.commit()
        }
        CATransaction.begin(); CATransaction.setAnimationDuration(calm ? 0 : 0.18); phones.opacity = on ? 1 : 0; CATransaction.commit()
        BuddyView.still {
            for (i, b) in meters.enumerated() { b.isHidden = !(beats && mode == .idle); b.bounds = CGRect(x: 0, y: 0, width: 3.6, height: 22); b.position = CGPoint(x: C + hole.width/2 + 30 + CGFloat(i)*7.2, y: hole.height/2); b.transform = CATransform3DMakeScale(1, [0.4, 0.85, 0.55, 1, 0.6][i], 1) }
            track.isHidden = !(big && timed)
        }
        func sway(_ l: CALayer, _ key: String, _ a: CGFloat, _ b: CGFloat, _ s: Double, _ start: Double = 0) {
            guard go, fast || battery.plugged && l !== face, l === face || !l.isHidden else { if l.animation(forKey: key) != nil { l.removeAnimation(forKey: key) }; return }; if l.animation(forKey: key) != nil { return }
            let m = CABasicAnimation(keyPath: key); m.fromValue = NSNumber(value: Double(a)); m.toValue = NSNumber(value: Double(b)); m.duration = s; m.timeOffset = start; m.autoreverses = true; m.repeatCount = .infinity; m.isRemovedOnCompletion = false
            m.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut); m.preferredFrameRateRange = fast ? CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60) : CAFrameRateRange(minimum: 8, maximum: 10, preferred: 10); l.add(m, forKey: key)
        }
        // a small, calm nod
        sway(face, "transform.translation.y", -0.8, 1.2, 0.42)
        for (i, b) in meters.enumerated() { sway(b, "transform.scale.y", [0.25, 0.4, 0.2, 0.35, 0.3][i], [0.8, 1, 0.85, 1, 0.75][i], [0.52, 0.44, 0.6, 0.48, 0.56][i], [0.1, 0.3, 0.2, 0, 0.35][i]) }
        // how far the song is. One slow slide to the end, so nothing has to count along
        BuddyView.still {
            run.removeAnimation(forKey: "run"); guard big, timed, let s = song else { return }
            let f = CGFloat(s.done(CACurrentMediaTime())), x = 165 - 330*(1 - f); run.position = CGPoint(x: x, y: 2); let left = s.length*(1 - Double(f))
            if s.playing, left > 0.5 { let a = CABasicAnimation(keyPath: "position.x"); a.fromValue = NSNumber(value: Double(x)); a.toValue = NSNumber(value: 165); a.duration = left; a.fillMode = .forwards; a.isRemovedOnCompletion = false; a.preferredFrameRateRange = CAFrameRateRange(minimum: 4, maximum: 10, preferred: 8); run.add(a, forKey: "run") }
        }
    }
    /// The open notch while music plays.
    private func player(_ c: CGContext) {
        guard let s = song else { return }
        let x = C - 78, y: CGFloat = timed ? 0 : 6, two = !s.artist.isEmpty
        c.T(Art.fit(s.title, 336, 28, .semibold, end: true), x, (two ? 124 : 136) + y, 28, .semibold); if two { c.T(Art.fit(s.artist, 336, 18, .medium, end: true), x, 151 + y, 18, .medium, Art.rgb(0xffffff, 0.7)) }
        buttons(c, x + 67, timed ? 214 : 194)
        // the way to the battery
        let b = "\(battery.level)%", w = Art.wide(b) + 58, box = CGRect(x: C + 272 - w, y: 56, width: w, height: 34), on = over == "battery"
        zones.append(Zone(id: "battery", name: "Show the battery, \(battery.level) percent", box: box) { [weak self] in self?.go(.open) }); c.R(box.minX, box.minY, w, 34, 17, Art.rgb(0xffffff, on ? 0.26 : 0.15))
        let bx = box.minX + 14, by = box.midY; c.setStrokeColor(Art.warm); c.setLineWidth(1.6); c.addPath(CGPath(roundedRect: CGRect(x: bx, y: by - 6, width: 22, height: 12), cornerWidth: 3.6, cornerHeight: 3.6, transform: nil)); c.strokePath(); c.R(bx + 23.4, by - 2.4, 2, 4.8, 1, Art.warm); c.R(bx + 2.4, by - 3.6, max(2, 17.2*CGFloat(battery.level)/100), 7.2, 1.6, low ? Art.amber : Art.warm)
        c.T(b, box.maxX - 14, by + 5.5, 16, .semibold, Art.warm, .right)
    }
    // MARK: the record. macOS turns it by itself, and only while the open notch can be seen
    private static let DISC: CGFloat = 33, SPOT = CGPoint(x: C - 273, y: 382)
    private let disc = CALayer(), shine = CALayer(), arm = CAShapeLayer(); private var pressed: (cover: CGImage?, scale: CGFloat)?
    /// For tests.
    var spinning: Bool { disc.animation(forKey: "spin") != nil }
    var armDown: Bool { !arm.isHidden && arm.affineTransform().isIdentity }
    private func record() {
        let show = mode == .open && song != nil, go = show && song!.playing, r = NotchView.DISC, at = NotchView.SPOT
        BuddyView.still {
            if disc.superlayer == nil {
                for l in [disc, shine] { l.bounds = CGRect(x: 0, y: 0, width: r*2, height: r*2); l.position = at; pages[.open]!.addSublayer(l) }
                // the arm turns around its foot, beside the record
                let p = CGMutablePath(); p.move(to: .zero); p.addLine(to: CGPoint(x: -3, y: 25)); p.addLine(to: CGPoint(x: -14, y: 39))
                arm.path = p; arm.fillColor = nil; arm.strokeColor = Art.warm; arm.lineWidth = 2.6; arm.lineCap = .round; arm.lineJoin = .round; arm.position = CGPoint(x: at.x + 37, y: at.y - 27)
                let foot = CAShapeLayer(); foot.path = CGPath(ellipseIn: CGRect(x: -4.6, y: -4.6, width: 9.2, height: 9.2), transform: nil); foot.fillColor = Art.warm
                let head = CAShapeLayer(), h = CGMutablePath(); h.move(to: CGPoint(x: -11.5, y: 36)); h.addLine(to: CGPoint(x: -15.5, y: 41)); head.path = h; head.strokeColor = Art.warm; head.lineWidth = 6; head.lineCap = .round; arm.addSublayer(foot); arm.addSublayer(head); pages[.open]!.addSublayer(arm)
            }
            for l in [disc, shine, arm] { l.isHidden = !show }
            if show, pressed == nil || pressed!.cover !== cover || pressed!.scale != scale { pressed = (cover, scale); disc.contents = Art.record(r, cover, scale); shine.contents = Art.shine(r, scale) }
            if !show { pressed = nil; disc.contents = nil; shine.contents = nil }
            if !go || calm {
                // stops where it is, not back at the start
                if spinning { if show, let t = disc.presentation()?.transform { disc.transform = t }; disc.removeAnimation(forKey: "spin") }
            } else if !spinning {
                let a = CABasicAnimation(keyPath: "transform.rotation.z"), from = atan2(disc.transform.m12, disc.transform.m11)
                a.fromValue = NSNumber(value: Double(from)); a.toValue = NSNumber(value: Double(from) + 2 * .pi); a.duration = 4; a.repeatCount = .infinity
                a.preferredFrameRateRange = CAFrameRateRange(minimum: 24, maximum: frugal ? 30 : 60, preferred: frugal ? 30 : 60); disc.add(a, forKey: "spin")
            }
        }
        CATransaction.begin(); CATransaction.setAnimationDuration(calm ? 0 : 0.45); CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut)); arm.setAffineTransform(go ? .identity : CGAffineTransform(rotationAngle: -0.42)); CATransaction.commit()
    }
    /// Where the time comes from, and why it can be wrong.
    private func about(_ c: CGContext) {
        c.T(battery.plugged ? "How long until full" : "How long you’ll last", C - 214, 106, 26, .semibold); var y: CGFloat = 170
        for (i, s) in Forecast.shared.story(battery).enumerated() { for l in Art.lines(s, 612, 17) { c.T(l, C - 306, y, 17, .medium, i == 0 ? Art.warm : Art.dim); y += 25 }; y += 11 }
        _ = button(c, "back", "Done", C + 306 - Art.wide("Done") - 36, 76, main: true) { [weak self] in self?.go(.open) }
    }
    /// Volume or brightness while you slide along the edge of the trackpad. Sixteen marks, one for each click you feel.
    private(set) var level: (kind: Edges.Kind, value: CGFloat) = (.volume, 0)
    private func meter(_ c: CGContext) {
        let y = hole.height + 30, x0 = C - 96, v = level.value, n = Steps.count, lit = v*CGFloat(n)
        if level.kind == .brightness {
            let x = C - 124, r = 4 + 2.5*v; c.O(x, y, r, Art.warm); for i in 0..<8 { let a = CGFloat(i)*(.pi/4), u = r + 3.5, w = u + 1.5 + 3*v; c.L(x + cos(a)*u, y + sin(a)*u, x + cos(a)*w, y + sin(a)*w, Art.warm, 2.2) }
        } else {
            let x = C - 134; c.setFillColor(Art.warm); c.move(to: CGPoint(x: x, y: y - 3.5)); for (a, b) in [(4, -3.5), (10, -9), (10, 9), (4, 3.5), (0, 3.5)] as [(CGFloat, CGFloat)] { c.addLine(to: CGPoint(x: x + a, y: y + b)) }; c.closePath(); c.fillPath()
            if v < 0.004 { c.L(x + 14, y - 4, x + 22, y + 4, Art.warm, 2.2); c.L(x + 22, y - 4, x + 14, y + 4, Art.warm, 2.2) }
            else { c.setStrokeColor(Art.warm); c.setLineWidth(2.2); c.setLineCap(.round); for (i, r) in ([5, 9.5] as [CGFloat]).enumerated() where i == 0 || v > 0.5 { c.addArc(center: CGPoint(x: x + 11, y: y), radius: r, startAngle: -0.8, endAngle: 0.8, clockwise: false); c.strokePath() } }
        }
        for i in 0..<n {
            let x = x0 + CGFloat(i)*13.2, f = min(1, max(0, lit - CGFloat(i))), near = max(0, 1 - abs(lit - CGFloat(i) - 0.5)/2.2), h = 15 + near*11
            c.L(x, y - h/2, x, y + h/2, Art.rail, 4); if f > 0.02 { c.saveGState(); c.setAlpha(f); c.L(x, y - h/2, x, y + h/2, Art.warm, 4); c.restoreGState() }
        }
        c.T("\(Int((v*100).rounded()))", C + 172, y + 7, 20, .semibold, Art.warm, .right)
    }
    func show(_ k: Edges.Kind, _ v: CGFloat) {
        if ![.idle, .alert, .level].contains(mode) || pull != nil { return }
        let same = mode == .level && level.kind == k && abs(level.value - v) < 0.002; level = (k, v); noteEnd = now() + 1.1; wake(after: 1.15); if same { return }
        if mode == .level { draw(.level); wake() } else { if let n = note { waiting = n }; go(.level) }
    }
    private func customise(_ c: CGContext) {
        c.T("Make it yours", C - 214, 96, 26, .semibold); var y: CGFloat = 142
        func row(_ name: String, _ list: [(String, Bool, ((CGContext, CGFloat, CGFloat) -> Void)?, (inout NotchLook) -> Void)]) {
            c.T(name, C - 306, y + 20, 16, .medium, Art.dim); var x = C - 150
            for (s, on, pic, set) in list {
                let w = pic != nil ? 58 : Art.wide(s, 15.5, on ? .semibold : .medium) + 30, id = name + s
                zones.append(Zone(id: id, name: "\(name): \(s)", box: CGRect(x: x, y: y - 3, width: w, height: 36), on: on) { [weak self] in guard let self else { return }; var l = self.look; set(&l); self.look = l })
                c.R(x, y - 3, w, 36, 18, on && pic == nil ? Art.warm : on || over == id ? Art.rgb(0x3b393e) : Art.rgb(0x1d1c1f)); if let p = pic { p(c, x + w/2, y + 15) } else { c.T(s, x + w/2, y + 20.5, 15.5, on ? .semibold : .medium, on ? Art.ink : Art.warm, .middle) }
                x += w + 8
            }
            y += 46
        }
        let colour = Art.rgb(NotchLook.colours[look.colour].1)
        row("Eyes", Eyes.allCases.map { e in (e.name, look.eyes == e, { e.still($0, $1, $2, 0.5, colour) }, { $0.eyes = e }) })
        row("Colour", NotchLook.colours.enumerated().map { i, n in (n.0, look.colour == i, { $0.O($1, $2, 9, Art.rgb(n.1)) }, { $0.colour = i }) })
        row("On the right", NotchLook.Right.allCases.map { r in (r.rawValue, look.right == r, nil, { $0.right = r }) })
        row("Tail", [("Hanging", look.tail, nil, { $0.tail = true }), ("Hidden", !look.tail, nil, { $0.tail = false })])
        row("Opens when you", [("Hover", look.hover, nil, { $0.hover = true }), ("Click", !look.hover, nil, { $0.hover = false })])
        row("In full screen", [("Stay", look.full, nil, { $0.full = true }), ("Hide with the menu bar", !look.full, nil, { $0.full = false })])
        _ = button(c, "back", "Done", C + 306 - Art.wide("Done") - 36, 66, main: true) { [weak self] in self?.go(.open) }
    }
    private var scale: CGFloat { (window?.backingScaleFactor ?? 2)*K }
    /// Only the page you can see is kept in memory.
    func draw(_ m: Mode) {
        guard let p = pages[m], m == mode || m == .idle else { return }
        if m == mode { zones = [] }
        let size = m == .idle || m == .level ? CGSize(width: NotchView.W, height: m == .idle ? 60 : 110) : CGSize(width: NotchView.W, height: 450), kept = zones
        let i = Art.image(size, scale: scale) { paint(m, $0) }; if m != mode { zones = kept }
        BuddyView.still { p.bounds = CGRect(origin: .zero, size: size); p.contents = i }; if m == .open { record() }; beatAlong()
    }
    func drawAll() { draw(.idle); if mode != .idle { draw(mode) } }
    override func viewDidChangeBackingProperties() { super.viewDidChangeBackingProperties(); drawAll() }

    // MARK: moving between sizes
    private let nl = Spring(200, 520, 40), nr = Spring(200, 520, 40), nh = Spring(44, 520, 40), nc = Spring(16, 520, 44), ex = Spring(-163, 480, 39), ey = Spring(22, 480, 39), ek = Spring(0.56, 480, 40), gx = Spring(0, 170, 20), gy = Spring(0, 170, 20)
    private var body2: [Spring] { [nl, nr, nh, nc] }
    private var eyes2: [Spring] { [ex, ey, ek, gx, gy] }
    private func place() {
        let ear: CGFloat = 72, half = hole.width/2, right = look.right != .none || focus != nil
        let (l, r, h, c): (CGFloat, CGFloat, CGFloat, CGFloat)
        switch mode {
        case .idle: (l, r, h, c) = (half + ear, half + (right ? ear : 8), hole.height, 15); (ex.t, ey.t, ek.t) = (-half - 36, hole.height/2, 0.54)
        case .alert: let b = note?.button != nil; (l, r, h, c) = (320, 320, b ? 206 : 154, 40); (ex.t, ey.t, ek.t) = (-232, b ? 118 : 104, 1.4)
        case .open: (l, r, h, c) = (360, 360, song == nil ? 356 : 436, 44); (ex.t, ey.t, ek.t) = playing ? (-268, 102, 0.86) : (-274, 98, 1.15)
        case .music: (l, r, h, c) = (300, 300, timed ? 262 : 244, 44); (ex.t, ey.t, ek.t) = (-184, timed ? 146 : 138, 1.55)
        case .about: (l, r, h, c) = (360, 360, battery.plugged ? 262 : 392, 44); (ex.t, ey.t, ek.t) = (-274, 98, 1.15)
        case .custom: (l, r, h, c) = (360, 360, 434, 44); (ex.t, ey.t, ek.t) = (-274, 88, 1.15)
        case .level: (l, r, h, c) = (220, 200, hole.height + 62, 30); (ex.t, ey.t, ek.t) = (-176, hole.height + 30, 0.86)
        case .drop: (l, r, h, c) = (220, 220, 134, 36); (ex.t, ey.t, ek.t) = (-124, 88, 1.3)
        }
        nl.t = l; nr.t = r; nh.t = h; nc.t = c
    }
    static func shape(_ l: CGFloat, _ r: CGFloat, _ h: CGFloat, _ c: CGFloat) -> CGPath {
        let p = CGMutablePath(), a = C - l, b = C + r, f = min(9, h/3), c = min(c, h/2), q = c*0.32
        p.move(to: CGPoint(x: a - f, y: 0)); p.addQuadCurve(to: CGPoint(x: a, y: f), control: CGPoint(x: a, y: 0)); p.addLine(to: CGPoint(x: a, y: h - c))
        p.addCurve(to: CGPoint(x: a + c, y: h), control1: CGPoint(x: a, y: h - q), control2: CGPoint(x: a + q, y: h)); p.addLine(to: CGPoint(x: b - c, y: h))
        p.addCurve(to: CGPoint(x: b, y: h - c), control1: CGPoint(x: b - q, y: h), control2: CGPoint(x: b, y: h - q)); p.addLine(to: CGPoint(x: b, y: f)); p.addQuadCurve(to: CGPoint(x: b + f, y: 0), control: CGPoint(x: b, y: 0))
        // a little above the screen, so no line of light shows at the very top
        p.addLine(to: CGPoint(x: b + f, y: -4)); p.addLine(to: CGPoint(x: a - f, y: -4)); p.closeSubpath(); return p
    }
    func go(_ m: Mode) {
        guard m != mode else { return }
        let was = mode; mode = m; over = nil; down = nil; if m != .alert { note = nil }
        if (m == .level) != (was == .level) { onLevel(m == .level) }
        place(); if was == .open { record() }; if m == .open && was != .custom && was != .about && was != .music || m == .music && was != .open { onOpen() }; if pages[m]?.contents == nil || m != .open || was == .about || was == .custom { draw(m) }
        CATransaction.begin(); CATransaction.setAnimationDuration(m == .idle ? 0.08 : 0.14); for (k, p) in pages { p.opacity = k == m ? 1 : 0 }; CATransaction.commit()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in guard let self else { return }; BuddyView.still { for (k, p) in self.pages where k != self.mode && k != .idle { p.contents = nil } } }
        if m == .idle, let n = waiting { waiting = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.say(n) } }
        NSAccessibility.post(element: self, notification: .layoutChanged); wake()
    }
    private var noteEnd = 0.0, pin = 0.0, glad = 0.0
    func say(_ n: Note, for s: Double = 7) {
        if mode == .open || mode == .music || mode == .about || mode == .custom || mode == .drop || mode == .level || pull != nil { waiting = n; return } // never interrupts what you are doing
        note = n; noteEnd = now() + s
        if mode == .alert { place(); draw(.alert); blink() } else { go(.alert) }
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [.announcement: n.title + ". " + n.text, .priority: NSAccessibilityPriorityLevel.medium.rawValue])
        wake(after: s + 0.05)
    }
    func close() { note = nil; pin = now() + 0.5; go(.idle) }
    func cheer(_ s: Double = 1.4) { glad = now() + s; wake(); wake(after: s + 0.02) }

    // MARK: eyes
    private(set) var mood = Mood.open
    private var shown = Mood.open, shut: CGFloat = 0, shutAt = 0.0, stir = CACurrentMediaTime(), glance = CGPoint.zero, glanceEnd = 0.0
    func blink() { shutAt = now(); wake() }
    private func feel(_ t: Double) -> Mood {
        if mode == .alert, let n = note { return n.mood }
        if mode == .drop || pull != nil { return .wide }
        if mode == .level { return level.value < 0.04 ? .sleep : level.value > 0.85 ? .wide : .open }
        if t < glad { return .happy }
        if low { return .half }
        if playing, focus == nil, [.idle, .open, .music].contains(mode) { return .happy }
        if mode == .idle, t - stir > 25 { return .sleep }
        return focus != nil ? .focus : .open
    }
    private func drawEyes() {
        let k = ek.v, x = C + ex.v + gx.v*k, y = ey.v + gy.v*k, b = look.eyes.box, g = look.eyes.gap
        let c = low && shown == .half ? Art.amber : Art.rgb(NotchLook.colours[look.colour].1), f: CGFloat = shown == .wide ? 1.18 : shown == .half ? 0.5 : shown == .focus ? 0.66 : 1
        for (i, s) in [-1, 1].enumerated() as EnumeratedSequence<[CGFloat]> {
            let X = x + s*g*k, e = eyeLayers[i], q = pupils[i], p = CGMutablePath(); var pupil: CGPath?
            if shown == .happy, shut < 0.5 { p.move(to: CGPoint(x: X - 9*k, y: y + 5*k)); p.addQuadCurve(to: CGPoint(x: X + 9*k, y: y + 5*k), control: CGPoint(x: X, y: y - 11*k)); e.fillColor = nil; e.strokeColor = c; e.lineWidth = 5.4*k; e.lineCap = .round }
            else if shown == .sleep { p.move(to: CGPoint(x: X - 7*k, y: y + 5*k)); p.addLine(to: CGPoint(x: X + 7*k, y: y + 5*k)); e.fillColor = nil; e.strokeColor = c; e.lineWidth = 4.6*k; e.lineCap = .round }
            else {
                let h = max(4, b.h*f*(1 - shut)), Y = y + (shown == .half ? 6*k : 0), r = min(b.r, h/2)*k
                let turn = CGAffineTransform(translationX: X, y: Y).rotated(by: shown == .focus ? s * -9 * .pi/180 : 0)
                p.addPath(CGPath(roundedRect: CGRect(x: -b.w*k/2, y: -h*k/2, width: b.w*k, height: h*k), cornerWidth: min(r, b.w*k/2), cornerHeight: r, transform: nil), transform: turn); e.fillColor = c; e.strokeColor = nil
                if look.eyes == .cat, h > 9 { let w = (shown == .wide ? 8 : 4.4)*k; let z = CGMutablePath(); z.addPath(CGPath(roundedRect: CGRect(x: -w/2 + gx.v*k*0.45, y: -h*0.3*k, width: w, height: h*0.6*k), cornerWidth: 2.2*k, cornerHeight: min(2.2*k, h*0.3*k), transform: nil), transform: turn); pupil = z }
            }
            e.path = p; q.path = pupil; q.fillColor = Art.ink
        }
        phones.position = CGPoint(x: x, y: y); phones.setAffineTransform(CGAffineTransform(scaleX: k, y: k))
    }

    // MARK: the tail, a rope of 13 points. Pull it: every notch is five minutes
    private struct Dot { var x: CGFloat, y: CGFloat, a: CGFloat, b: CGFloat; init(x: CGFloat, y: CGFloat) { self.x = x; self.y = y; a = x; b = y } }
    private var rope = [Dot](repeating: Dot(x: 0, y: 0), count: 13), pull: CGPoint?, pullFrom = CGPoint.zero, len: CGFloat = 44, wag: CGFloat = 0, sway: CGFloat = 0, ropeStill = false, ruled = -1
    private var rootX: CGFloat { C + min(104, hole.width/2 - 14) }
    private var tailGoal: CGFloat { !look.tail || mode != .idle ? 0 : focus.map { REST + CGFloat($0.left/60)*2.4 } ?? REST }
    var pulled: Int { pull == nil ? 0 : Int(min(12, max(0, ((len - REST - 6)/STEP).rounded())))*5 }
    var tip: CGPoint { CGPoint(x: rope[12].x, y: rope[12].y) }
    private func swing(_ dt: CGFloat, _ t: Double) {
        len += ((pull != nil ? len : tailGoal) - len)*(1 - exp(-dt*9))
        let ry = nh.v - 14, seg = max(0.6, (len + 14)/12), n = max(1, Int((dt/0.008).rounded())), d = dt/CGFloat(n), was = rope, drag: CGFloat = pull != nil || wag > 0 || sway > 0 ? 0.985 : 0.965
        for _ in 0..<n {
            for i in 1..<13 {
                let u = CGFloat(i)/12, vx = (rope[i].x - rope[i].a)*drag, vy = (rope[i].y - rope[i].b)*drag
                let side = CGFloat(sin(t*2.6 + Double(u)*1.5))*320*sway + CGFloat(sin(t*22))*1500*wag, curl = u > 0.65 && pull == nil ? (u - 0.65)*2600 : 0
                rope[i].a = rope[i].x; rope[i].b = rope[i].y; rope[i].x += vx + (side*u + curl)*d*d; rope[i].y += vy + (1500 - curl*0.5)*d*d
            }
            for _ in 0..<14 {
                rope[0].x = rootX; rope[0].y = ry; if let p = pull { rope[12].x = p.x; rope[12].y = p.y }
                for i in 1..<13 { let dx = rope[i].x - rope[i-1].x, dy = rope[i].y - rope[i-1].y, l = max(0.001, hypot(dx, dy)), e = (l - seg)/l; if i > 1 { rope[i-1].x += dx*e*0.5; rope[i-1].y += dy*e*0.5 }; let k: CGFloat = i > 1 ? 0.5 : 1; rope[i].x -= dx*e*k; rope[i].y -= dy*e*k }
            }
        }
        wag = max(0, wag - dt*0.9); sway = max(0, sway - dt*0.4)
        ropeStill = pull == nil && wag == 0 && sway == 0 && zip(rope, was).allSatisfy { abs($0.x - $1.x) < 0.05 && abs($0.y - $1.y) < 0.05 }
        unrest = zip(rope, was).map { max(abs($0.x - $1.x), abs($0.y - $1.y)) }.max()!
        tailLayer.isHidden = len < 6; if tailLayer.isHidden { ropeStill = true; return }
        let p = CGMutablePath(); p.move(to: CGPoint(x: rope[0].x, y: rope[0].y))
        for i in 1..<12 { p.addQuadCurve(to: CGPoint(x: (rope[i].x + rope[i+1].x)/2, y: (rope[i].y + rope[i+1].y)/2), control: CGPoint(x: rope[i].x, y: rope[i].y)) }
        p.addLine(to: tip); tailLayer.path = p
    }
    /// The ruler beside a pulled tail, on its own dark tag so it can be read over any window.
    private func drawRule() {
        let m = pull == nil ? -1 : pulled; if m == ruled { return }; ruled = m
        if m < 0 { rule.contents = nil; return }
        let size = CGSize(width: 250, height: STEP*12 + 44), i = Art.image(size, scale: scale) { c in
            let y = { (v: Int) in 22 + CGFloat(v)/5*NotchView.STEP }; c.R(0, 0, 44, size.height, 22, Art.ink)
            for v in stride(from: 0, through: 60, by: 5) { let w: CGFloat = v == m ? 24 : v % 15 == 0 ? 18 : 11; c.L(22 - w/2, y(v), 22 + w/2, y(v), v == m ? Art.warm : v < m ? Art.dim : Art.rgb(0x5a575c), v == m ? 3.4 : 1.8) }
            let big = m > 0, a = big ? "\(m)" : "Pull to set a timer", w = big ? Art.wide(a, 46, .light, kern: -1.5) + Art.wide("min", 17, .medium) + 44 : Art.wide(a, 16, .medium) + 32, h: CGFloat = big ? 60 : 38, top = min(size.height - h, max(0, y(m) - h/2))
            c.R(52, top, w, h, big ? 22 : 19, Art.ink); if big { c.T(a, 70, top + 46, 46, .light, Art.warm, kern: -1.5); c.T("min", 76 + Art.wide(a, 46, .light, kern: -1.5), top + 46, 17, .medium, Art.dim) } else { c.T(a, 68, top + 24.5, 16) }
        }
        rule.bounds = CGRect(origin: .zero, size: size); rule.position = CGPoint(x: rootX + 72, y: nh.t + REST + 6 - 22 - 14); rule.contents = i
    }

    // MARK: files
    /// settled: the pointer has left since files were dropped, so it may open things again.
    private(set) var reveal = false, taken: Sheet?; private var restAt = 0.0, settled = true
    private func sort() {
        let n = pocket.sheets.count, step = reveal ? min(96, 560/CGFloat(max(1, n))) : min(62, 300/CGFloat(max(1, n))), mid = C - (n < 3 ? 52 : 0)
        for (i, s) in pocket.sheets.enumerated() {
            s.x.t = mid + (CGFloat(i) - CGFloat(n - 1)/2)*step; s.y.t = hole.height + (reveal ? 122 : 22) + CGFloat(i % 2)*5
            s.q.t = (reveal ? [-3, 2, -1] : [-2, 1.5, -1])[i % 3]; s.k.t = reveal ? 0.66 : 0.44
        }
    }
    func keep(_ urls: [URL]) {
        var got = false; for u in urls { if let s = pocket.add(u) { got = true; s.x.v = mouse.x; s.y.v = min(nh.v, mouse.y + 40); s.k.v = 0.62; papers.addSublayer(s.layer) } }
        if got { cheer() }; settled = false; pin = now() + 0.7; go(.idle); wake()
    }

    // MARK: pointer
    private(set) var mouse = CGPoint(x: -999, y: -999); private var inSince = 0.0, outSince = 0.0, looked = CGPoint.zero
    private func inBody(_ p: CGPoint, _ m: CGFloat = 0) -> Bool { p.x > C - nl.v - m && p.x < C + nr.v + m && p.y < nh.v + m && p.y >= -2 }
    private func sheet(at p: CGPoint) -> Sheet? { mode == .idle && !inBody(p) ? pocket.sheets.last { $0.contains(p) } : nil }
    private func onTail(_ p: CGPoint) -> Bool { mode == .idle && look.tail && !inBody(p) && rope.contains { hypot($0.x - p.x, $0.y - p.y) < 13 } }
    /// True where a click belongs to the notch and not to the window behind it.
    func owns(_ p: CGPoint) -> Bool { pull != nil || taken != nil || inBody(p) || onTail(p) || sheet(at: p) != nil }
    func nearDrop(_ p: CGPoint) -> Bool { abs(p.x - C) < 290 && p.y < hole.height + 96 && p.y >= -2 }
    /// Called whenever the pointer moves, anywhere on the Mac.
    func pointer(_ p: CGPoint) {
        mouse = p; let t = now(); if t - stir > 25 { wake() }; stir = t
        hover(t); onTouch(owns(p)); if playing, mode == .idle, abs(p.x - C) < nl.v + 60, p.y < hole.height + 60, p.y >= -2 { dance() }
        let dx = p.x - C - ex.v, dy = p.y - ey.v, l = max(1, hypot(dx, dy)), k = min(1, l/70), g = CGPoint(x: dx/l*7*k, y: dy/l*6*k)
        // far away and on Lowest, the eyes stay put
        if mode != .alert, !(frugal && l > 420), hypot(g.x - looked.x, g.y - looked.y) > 0.5 { looked = g; glanceEnd = 0; wake() }
        let z = mode == .idle ? nil : zones.last { $0.box.contains(p) }?.id
        if z != over { over = z; if mode != .idle { draw(mode) } }
    }
    private func hover(_ t: Double) {
        if pull != nil || taken != nil || mode == .drop || t < pin { return }
        if !settled, mode == .idle { if abs(mouse.x - C) < nl.t + 60, mouse.y < hole.height + 60, mouse.y > -10 { return }; settled = true }
        switch mode {
        case .idle:
            if inBody(mouse), look.hover { if inSince == 0 { inSince = t; wake(after: 0.05) } else if t - inSince > 0.04 { inSince = 0; go(home) } } else { inSince = 0 }
            let n = pocket.sheets.count, w = (pocket.sheets.map { abs($0.x.v - C) }.max() ?? 0) + 40
            let r = n > 0 && !inBody(mouse) && abs(mouse.x - C) < w && mouse.y >= nh.v && mouse.y < nh.v + (reveal ? 140 : 30)
            // only when the pointer rests there, not when it passes by on its way to the menu bar
            if !r { restAt = 0; if reveal { reveal = false; wake() } } else if restAt == 0 { restAt = t; wake(after: 0.28) } else if !reveal, t - restAt > 0.26 { reveal = true; wake() }
        case .level: reveal = false; restAt = 0; inSince = 0; if t > noteEnd { pin = t + 0.3; go(.idle) }
        case .alert:
            reveal = false; restAt = 0; if inBody(mouse) { if noteEnd < t + 1.5 { noteEnd = t + 1.5; wake(after: 1.55) } } else if t > noteEnd { close() }
        default:
            // counts as inside from the first moment, while it is still growing
            let grown = mouse.x > C - nl.t - 18 && mouse.x < C + nr.t + 18 && mouse.y < nh.t + 18 && mouse.y >= -2
            reveal = false; restAt = 0; if grown || inBody(mouse, 18) { outSince = 0 } else if look.hover { if outSince == 0 { outSince = t; wake(after: 0.2) } else if t - outSince > 0.18 { outSince = 0; go(.idle) } }
        }
    }
    /// A click somewhere else on the Mac.
    func clickedAway() { if mode == .open || mode == .music || mode == .about || mode == .custom { go(.idle) } }
    private func at(_ e: NSEvent) -> CGPoint { let p = convert(e.locationInWindow, from: nil); return CGPoint(x: p.x/K, y: p.y/K) }
    override func mouseMoved(with e: NSEvent) { pointer(at(e)) }
    override func mouseEntered(with e: NSEvent) { pointer(at(e)) }
    override func mouseExited(with e: NSEvent) { pointer(at(e)) }
    override func mouseDown(with e: NSEvent) {
        let p = at(e); mouse = p; pullFrom = p; down = nil
        if let s = sheet(at: p) { taken = s; return }
        if onTail(p) { pull = p; stretch(p); drawRule(); wake(); return }
        down = zones.last { $0.box.contains(p) }?.id; if down != nil, mode == .music || mode == .open { draw(mode) }
    }
    private func stretch(_ p: CGPoint) {
        let ry = nh.t - 14, dx = p.x - rootX, dy = max(30, p.y - ry), l = max(1, hypot(dx, dy)), m = min(REST + STEP*12 + 24, max(REST + 14, l)); len = m - 14; pull = CGPoint(x: rootX + dx/l*m, y: ry + dy/l*m)
    }
    override func mouseDragged(with e: NSEvent) {
        let p = at(e); mouse = p
        if pull != nil { let was = pulled; stretch(p); if pulled != was { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }; wake(); return }
        if let s = taken, hypot(p.x - pullFrom.x, p.y - pullFrom.y) > 4 {
            let i = NSDraggingItem(pasteboardWriter: s.url as NSURL), w = Sheet.size.width*s.k.v*K, h = Sheet.size.height*s.k.v*K
            if let c = s.layer.contents { i.setDraggingFrame(CGRect(x: s.x.v*K - w/2, y: s.y.v*K - h, width: w, height: h), contents: NSImage(cgImage: c as! CGImage, size: CGSize(width: w, height: h))) }
            BuddyView.still { s.layer.isHidden = true }; beginDraggingSession(with: [i], event: e, source: self).animatesToStartingPositionsOnCancelOrFail = true
        }
    }
    override func mouseUp(with e: NSEvent) {
        let p = at(e); mouse = p
        if pull != nil { let m = pulled, moved = hypot(p.x - pullFrom.x, p.y - pullFrom.y); release(m, moved: moved); return }
        if let s = taken { taken = nil; NSWorkspace.shared.open(s.url); return }
        if let z = zones.last(where: { $0.box.contains(p) }) { let d = down; down = nil; if z.id == d { z.act() }; if d != nil, mode == .music || mode == .open { draw(mode) } } else if mode == .idle, inBody(p) { inSince = 0; go(home) }
        down = nil
    }
    func release(_ m: Int, moved: CGFloat) {
        pull = nil
        if m > 0 { focus = Focus(total: Double(m)*60, end: Date().addingTimeInterval(Double(m)*60)); cheer(0.9) } else if moved < 6 { wag = 1; cheer(1.2) } else { focus = nil }
        drawRule(); draw(.idle); wake()
    }
    /// For tests: pulls the tail to a point without a mouse.
    func tug(_ p: CGPoint) { mouse = p; pullFrom = tip; stretch(p); wake() }
    override func rightMouseDown(with e: NSEvent) {
        let p = at(e), m = NSMenu()
        let add = { (t: String, f: @escaping () -> Void) in let i = NSMenuItem(title: t, action: #selector(Act.run), keyEquivalent: ""); let a = Act(f); i.target = a; i.representedObject = a; m.addItem(i) }
        if let s = sheet(at: p) {
            add("Open") { NSWorkspace.shared.open(s.url) }; add("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([s.url]) }; m.addItem(.separator()); add("Take Out of the Notch") { [weak self] in self?.pocket.remove(s); self?.wake() }
        } else { if focus != nil { add("Stop Timer") { [weak self] in self?.focus = nil; self?.drawAll() } }; add("Clean Keyboard") { [weak self] in self?.onClean() }; add("Customise…") { [weak self] in guard let self else { return }; self.pin = self.now() + 4; self.go(.custom) }; add("Hide the Notch") { [weak self] in self?.onHide() }; if AppDelegate.notchOnly { add("Quit This Test") { NSApp.terminate(nil) } } }
        NSMenu.popUpContextMenu(m, with: e, for: self)
    }
    private final class Act: NSObject { let f: () -> Void; init(_ f: @escaping () -> Void) { self.f = f }; @objc func run() { f() } }

    // MARK: files coming in and going out
    private func spot(_ i: NSDraggingInfo) -> CGPoint { let p = convert(i.draggingLocation, from: nil); return CGPoint(x: p.x/K, y: p.y/K) }
    override func draggingEntered(_ i: NSDraggingInfo) -> NSDragOperation { draggingUpdated(i) }
    override func draggingUpdated(_ i: NSDraggingInfo) -> NSDragOperation {
        if i.draggingSource as? NotchView === self { return [] }
        mouse = spot(i); stir = now()
        if nearDrop(mouse) || inBody(mouse, 20) { if mode != .drop { go(.drop) }; return pocket.sheets.count < Pocket.most ? .copy : [] }
        if mode == .drop { go(.idle) }; return []
    }
    override func draggingExited(_ i: NSDraggingInfo?) { if mode == .drop { go(.idle) } }
    override func draggingEnded(_ i: NSDraggingInfo) { if mode == .drop { go(.idle) } }
    override func performDragOperation(_ i: NSDraggingInfo) -> Bool {
        let b = i.draggingPasteboard, urls = b.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        if !urls.isEmpty { keep(urls); return true }
        // photos and mail attachments are only written once you drop them
        guard let all = b.readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver], !all.isEmpty else { return false }
        for r in all.prefix(Pocket.most) {
            let spot = Pocket.folder.appendingPathComponent(UUID().uuidString); try? FileManager.default.createDirectory(at: spot, withIntermediateDirectories: true)
            r.receivePromisedFiles(atDestination: spot, options: [:], operationQueue: .main) { [weak self] u, e in if e == nil { self?.keep([u]) } }
        }
        return true
    }
    /// Only ever hands out copies, so a file is never moved from where it lives.
    func draggingSession(_ s: NSDraggingSession, sourceOperationMaskFor c: NSDraggingContext) -> NSDragOperation { .copy }
    func draggingSession(_ s: NSDraggingSession, endedAt p: NSPoint, operation o: NSDragOperation) {
        guard let t = taken else { return }; taken = nil
        if o == [] { BuddyView.still { t.layer.isHidden = false } } else { pocket.remove(t); cheer() }
        reveal = false; wake()
    }

    // MARK: every frame, only while something moves
    private var link: AnyObject?, clockTimer: Timer?, last = 0.0
    private(set) var frames = 0
    /// Tests step time by hand.
    var byHand = false
    var unrest: CGFloat = 0
    var now: () -> Double = { CACurrentMediaTime() }
    var moving: Bool { link != nil }
    var visible: () -> Bool = { true }
    func wake() {
        guard !byHand, link == nil, window != nil, visible() else { return }
        last = 0
        if #available(macOS 14, *) {
            let l = displayLink(target: self, selector: #selector(beat(_:))), top: Float = frugal || ProcessInfo.processInfo.isLowPowerModeEnabled ? 60 : 120
            l.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: top, preferred: top); l.add(to: .main, forMode: .common); link = l
        } else { let t = Timer(timeInterval: 1/60, repeats: true) { [weak self] _ in self?.beat(at: CACurrentMediaTime()) }; RunLoop.main.add(t, forMode: .common); link = t }
    }
    func wake(after s: Double) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { [weak self] in guard let self else { return }; self.hover(now()); self.wake() } }
    func rest() { if #available(macOS 14, *), let l = link as? CADisplayLink { l.invalidate() } else { (link as? Timer)?.invalidate() }; link = nil }
    @available(macOS 14, *) @objc private func beat(_ l: CADisplayLink) { beat(at: l.targetTimestamp) }
    private func beat(at t: Double) { let dt = last == 0 ? 1/120 : min(0.033, max(0.001, t - last)); last = t; if step(CGFloat(dt), t) { rest() } }
    /// Moves everything on. Returns true when there is nothing left to do.
    @discardableResult func step(_ dt: CGFloat, _ t: Double) -> Bool {
        frames += 1; hover(t)
        let want = feel(t); if want != mood { mood = want; shutAt = t }
        let b = (t - shutAt)/0.17; shut = b >= 0 && b < 1 ? CGFloat(sin(b * .pi)) : 0; if b > 0.4 || calm { shown = mood }
        if mode == .alert { gx.t = 5; gy.t = 0 } else if mode == .level { gx.t = 2 + 5*level.value; gy.t = 0 } else if t < glanceEnd { gx.t = glance.x; gy.t = glance.y } else if mouse.x > -900, t - stir < 6 || mode != .idle { gx.t = looked.x; gy.t = looked.y } else { gx.t = 0; gy.t = 0 }
        sort(); var still = true
        let all = body2 + eyes2 + pocket.sheets.flatMap { [$0.x, $0.y, $0.q, $0.k] }
        if calm { for s in all { s.jump() } } else { let n = max(1, Int((dt/0.005).rounded())); for _ in 0..<n { for s in all { s.run(dt/CGFloat(n)) } }; for s in all where !s.resting(s === ek || s.t < 1 && s.t > 0 ? 0.002 : 0.05) { still = false } }
        BuddyView.still {
            let p = NotchView.shape(nl.v, nr.v, max(hole.height*0.8, nh.v), max(6, nc.v)), big = nh.v > hole.height + 12
            body.path = p; body.shadowPath = big ? p : nil; body.shadowOpacity = big ? Float(min(0.38, (nh.v - hole.height)/300)) : 0
            // the clip is only needed while the shape is changing
            if still { inside.mask = nil } else { hole2.path = p; if inside.mask == nil { inside.mask = hole2 } }
            drawEyes(); swing(dt, t); drawRule(); for s in pocket.sheets { s.place() }
        }
        return still && ropeStill && b >= 1 && shown == mood && abs(len - (pull != nil ? len : tailGoal)) < 0.3
    }
    /// Once a second while a timer runs, otherwise not at all.
    private func pulse() {
        clockTimer?.invalidate(); clockTimer = nil; draw(.idle); wake()
        guard focus != nil else { return }
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self, let f = self.focus else { return }
            if f.left <= 0 { self.finish(f) } else { self.draw(.idle); if self.mode == .open, Int(f.left) % 30 == 0 { self.draw(.open) }; if abs(self.len - self.tailGoal) > 1.2 { self.wake() } }
        }
        t.tolerance = 0.1; RunLoop.main.add(t, forMode: .common); clockTimer = t
    }
    func finish(_ f: Focus) {
        focus = nil; onDone()
        say(Note(title: "That’s \(Int((f.total/60).rounded())) minutes", text: "Look at something far away for a bit.", mood: .happy, button: "Take five") { [weak self] in self?.focus = Focus(total: 300, end: Date().addingTimeInterval(300)); self?.close() }, for: 14)
    }
    /// A small sign of life now and then: a blink, a look around, a swing of the tail.
    func fidget() {
        let t = now(); guard mode == .idle, visible() else { return }
        if playing { return }
        if t - stir > 25 { if mood != .sleep { wake() }; return }
        shutAt = t; if t - stir > 4, !calm { glance = CGPoint(x: [0, -6, 6, 4][Int.random(in: 0..<4)], y: [0, 0, 3][Int.random(in: 0..<3)]); glanceEnd = t + 1.6; wake(after: 1.65) }
        if look.tail, !calm, Int.random(in: 0..<3) == 0 { sway = 1 }
        wake()
    }

    // MARK: for VoiceOver
    override func isAccessibilityElement() -> Bool { false }
    override func accessibilityChildren() -> [Any]? {
        var list = mode == .idle ? [Zone(id: "body", name: "Notch, battery \(battery.level) percent, \(battery.statusLine)", box: CGRect(x: C - nl.t, y: 0, width: nl.t + nr.t, height: nh.t)) { [weak self] in guard let self else { return }; self.pin = self.now() + 8; self.go(self.home) }] : zones
        if mode == .music, let s = song { list.insert(Zone(id: "text", name: s.artist.isEmpty ? s.title : s.title + ", " + s.artist, box: CGRect(x: C - 78, y: 80, width: 330, height: 70)) {}, at: 0) }
        if mode == .open { list.insert(Zone(id: "text", name: headline.0 + ". " + headline.1, box: CGRect(x: C - 214, y: 66, width: 420, height: 66)) {}, at: 0) }
        return list.map { z in let e = Spot(z.act); e.setAccessibilityParent(self); e.setAccessibilityRole(z.id == "text" ? .staticText : .button); e.setAccessibilityLabel(z.name); if let on = z.on { e.setAccessibilityValue(on ? "On" : "Off") }; e.setAccessibilityFrameInParentSpace(CGRect(x: z.box.minX*K, y: bounds.height - z.box.maxY*K, width: z.box.width*K, height: z.box.height*K)); return e }
    }
    private final class Spot: NSAccessibilityElement { let act: () -> Void; init(_ a: @escaping () -> Void) { act = a; super.init() }; override func accessibilityPerformPress() -> Bool { act(); return true } }
}
