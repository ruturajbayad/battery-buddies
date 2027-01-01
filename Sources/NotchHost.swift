import AppKit
import Combine

/// Puts the notch on screen and feeds it: battery, power use, calendar, pointer.
final class NotchHost {
    let model = Model.shared, view: NotchView
    private(set) var panel: Overlay?, bag = Set<AnyCancellable>(), monitors: [Any] = [], timers: [Timer] = [], before = BatteryState.read()
    private var dragCount = NSPasteboard(name: .drag).changeCount, dragging = false, asked = false, quieted: [String: Double] = [:], told: Date?, lastSwap = 0.0, on = false, paused = false
    /// The Mac's own screen, if it has a notch and is in use.
    static var screen: NSScreen? { NSScreen.screens.first { $0.safeAreaInsets.top > 0 && $0.auxiliaryTopLeftArea != nil && $0.auxiliaryTopRightArea != nil } }

    init(_ store: UserDefaults) {
        view = NotchView(store)
        view.visible = { [weak self] in self?.panel?.isVisible == true && self?.paused == false }
        view.onTouch = { [weak self] mine in guard let self, let p = self.panel else { return }; let through = !mine && !self.dragging; if p.ignoresMouseEvents != through { p.ignoresMouseEvents = through } }
        view.onLevel = { [weak self] on in if on { self?.place() } else { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self?.place() } } }
        Edges.shared.show = { [weak self] k, v in self?.view.show(k, v) }
        model.$edges.removeDuplicates().receive(on: DispatchQueue.main).sink { [weak self] on in Edges.shared.set(on); self?.place() }.store(in: &bag)
        view.onClean = { [weak self] in
            self?.view.close(); let c = Cleaner.shared; c.start(); guard let n = c.note else { return }
            // it didn't start: say why, right here
            self?.view.say(.init(title: c.needsAccess ? "Cleaning needs your OK once" : "The keyboard stays on", text: n, mood: .wide, button: c.needsAccess ? "Allow…" : nil) { self?.view.close(); c.askAccess() }, for: 12)
        }
        view.onMusic = { Music.shared.press($0) }
        Music.shared.changed = { [weak self] in guard let v = self?.view else { return }; let m = Music.shared; v.cover = m.cover; v.song = m.song; if v.mode == .open || v.mode == .music || m.song?.playing == true { m.wantCover() } }
        Music.shared.trouble = { [weak self] t in
            guard case .refused(let a) = t else { return }
            self?.view.close(); self?.view.say(.init(title: "\(a.name) needs your OK once", text: "Allow it under Automation in Settings.", mood: .wide, button: "Open Settings") { self?.view.close(); NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!) }, for: 12)
        }
        view.onFull = { [weak self] in self?.place() }
        view.onHide = { [weak self] in self?.model.notch = false }
        view.onOpen = { [weak self] in self?.opened() }
        view.onDone = { NSSound(named: "Glass")?.play() }
        view.onAwake = { [weak self] in StayAwake.shared.set(!StayAwake.shared.on); self?.feed() }
        view.onSaver = { PowerSaver.shared.set(!PowerSaver.shared.on) }
        view.onQuit = { [weak self] in self?.quitHog() }
        view.onAskDay = { [weak self] in
            if Day.refused { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!) } else { NSApp.activate(ignoringOtherApps: true); Day.shared.ask { _ in self?.feed() } }
        }
        Day.shared.changed = { [weak self] in self?.feed() }
        model.$notch.removeDuplicates().receive(on: DispatchQueue.main).sink { [weak self] _ in self?.place() }.store(in: &bag)
        model.$battery.removeDuplicates().receive(on: DispatchQueue.main).sink { [weak self] b in self?.battery(b) }.store(in: &bag)
        PowerSaver.shared.objectWillChange.receive(on: DispatchQueue.main).sink { [weak self] in self?.saverChanged() }.store(in: &bag)
        model.$pace.receive(on: DispatchQueue.main).sink { [weak self] _ in self?.feed() }.store(in: &bag)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification).sink { [weak self] _ in self?.place() }.store(in: &bag)
        let w = NSWorkspace.shared.notificationCenter
        w.publisher(for: NSWorkspace.activeSpaceDidChangeNotification).sink { [weak self] _ in for d in [0, 0.3, 1] { DispatchQueue.main.asyncAfter(deadline: .now() + d) { self?.place() } } }.store(in: &bag)
        w.publisher(for: NSWorkspace.didWakeNotification).sink { [weak self] _ in Energy.shared.forget(); Day.shared.look(); self?.place(); self?.feed() }.store(in: &bag)
        w.publisher(for: NSWorkspace.didTerminateApplicationNotification).receive(on: DispatchQueue.main).sink { [weak self] n in
            if let a = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication, a.processIdentifier == self?.view.hog?.pid { self?.hogGone(a.localizedName ?? "It") }
        }.store(in: &bag)
    }

    /// Shows or hides the notch, right over the real one. It stays put between desktops and full-screen apps, unless you chose to hide it there: macOS only tells apps about a switch once it is over, so hiding always means coming back late.
    func place() {
        // with the notch switched off it still appears for a moment to show the volume or brightness
        let brief = AppDelegate.edgeTest || !model.notch; if brief, on { stop() }
        guard model.notch || model.edges, let s = NotchHost.screen, let l = s.auxiliaryTopLeftArea, let r = s.auxiliaryTopRightArea else { stop(); return }
        let K = NotchView.K; view.hole = CGSize(width: (r.minX - l.maxX)/K, height: s.safeAreaInsets.top/K)
        let size = view.frame.size, at = NSRect(x: (((l.maxX + r.minX)/2 - size.width/2)*2).rounded()/2, y: s.frame.maxY - size.height, width: size.width, height: size.height)
        if panel == nil { let p = Overlay(view, level: NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1), clickThrough: true); p.isMovableByWindowBackground = false; p.acceptsMouseMovedEvents = true; panel = p }
        if panel!.frame != at { panel!.setFrame(at, display: true) }
        // set once: setting it again makes macOS take the window out and put it back, which can be seen as a blink
        let everywhere: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]; if panel!.collectionBehavior != everywhere { panel!.collectionBehavior = everywhere }
        let show = wanted(s)
        if show != panel!.isVisible { if show { panel!.orderFrontRegardless(); view.drawAll(); view.wake() } else { view.rest(); panel!.orderOut(nil) } }
        if !brief { start() }
    }
    /// Volume and brightness show even during a film.
    private func wanted(_ s: NSScreen) -> Bool { view.mode == .level || !AppDelegate.edgeTest && model.notch && (view.look.full || Spaces.barShows(s)) }
    /// Full-screen apps can hide and show the menu bar at any time.
    private func follow() { if let p = panel, let s = NotchHost.screen, p.isVisible != wanted(s) { place() } }
    private func start() {
        if on { return }; on = true
        let here = { [weak self] (e: NSEvent) -> Void in self?.moved(e) }
        for m in [NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .leftMouseDown, .leftMouseUp, .rightMouseDown], handler: here), NSEvent.addLocalMonitorForEvents(matching: [.leftMouseUp]) { here($0); return $0 }] { if let m { monitors.append(m) } }
        clocks(); Day.shared.start(); Music.shared.start(); feed(); minute()
    }
    /// Nobody can see the notch while the screen is off, so nothing ticks. macOS also stops drawing then, so it begins afresh afterwards.
    func screen(off: Bool) {
        paused = off; view.rest(); for t in timers { t.invalidate() }; timers = []
        if off { return }
        if on { clocks(); Energy.shared.forget(); feed() }; place(); view.wake()
    }
    private func clocks() {
        if paused { return }
        repeating(5, 2) { [weak self] in self?.view.fidget() }
        repeating(1.5, 0.5) { [weak self] in self?.follow() }
        repeating(30, 5) { [weak self] in self?.minute() }
    }
    private func stop() {
        guard on else { return }; on = false
        for m in monitors { NSEvent.removeMonitor(m) }; monitors = []; for t in timers { t.invalidate() }; timers = []
        view.rest(); panel?.orderOut(nil); StayAwake.shared.set(false); Energy.shared.forget(); Music.shared.stop()
    }
    private func repeating(_ s: Double, _ slack: Double, _ f: @escaping () -> Void) { let t = Timer(timeInterval: s, repeats: true) { _ in f() }; t.tolerance = slack; RunLoop.main.add(t, forMode: .common); timers.append(t) }

    // MARK: pointer
    private func moved(_ e: NSEvent) {
        guard let p = panel, p.isVisible else { return }
        let m = NSEvent.mouseLocation, u = CGPoint(x: (m.x - p.frame.minX)/NotchView.K, y: (p.frame.maxY - m.y)/NotchView.K)
        switch e.type {
        case .leftMouseDown, .rightMouseDown: dragCount = NSPasteboard(name: .drag).changeCount; dragging = false; if !view.owns(u) { view.clickedAway() }; return
        case .leftMouseUp: if dragging { dragging = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in guard let self else { return }; self.view.onTouch(self.view.owns(self.view.mouse)) } }; return
        // something is being dragged up here: let the notch catch it
        case .leftMouseDragged: if view.nearDrop(u), NSPasteboard(name: .drag).changeCount != dragCount { dragging = true; p.ignoresMouseEvents = false; return }; if dragging { return }
        default: break
        }
        view.pointer(u)
    }

    // MARK: what the Mac is doing
    private func feed() {
        let v = view, b = model.battery
        v.saver = PowerSaver.shared.on; v.saverBusy = PowerSaver.shared.busy; v.awake = StayAwake.shared.on; v.meeting = Day.shared.next; v.canAsk = !Day.allowed
        v.frugal = model.pace == .lowest || (model.pauseLow && ProcessInfo.processInfo.isLowPowerModeEnabled); v.calm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        v.battery = b; v.hog = Energy.shared.hog(b); v.drawAll(); v.wake()
    }
    private func opened() {
        Music.shared.wantCover()
        // the slower looks wait until the notch has finished opening, so nothing holds up the movement
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { [weak self] in guard let self, self.view.mode != .idle else { return }; Day.shared.look(); Energy.shared.sample(); self.feed() }
        if Energy.shared.span < 5 { DispatchQueue.main.asyncAfter(deadline: .now() + 5.2) { [weak self] in if let m = self?.view.mode, m == .open || m == .music { Energy.shared.sample(); self?.feed() } } }
    }
    private func minute() {
        let b = model.battery
        if !b.plugged { Energy.shared.sample() }
        if StayAwake.shared.on, !b.plugged, b.level <= 10 { StayAwake.shared.set(false) }
        feed(); meetingSoon(); hogAlert()
    }
    private func battery(_ b: BatteryState) {
        let a = before; before = b
        if b.plugged != a.plugged { Energy.shared.forget() }
        feed(); guard on, b.present else { return }
        let s = view.headline, now = CACurrentMediaTime()
        if b.plugged != a.plugged {
            // a loose cable shouldn't make it chatter
            if now - lastSwap > 4 { if b.plugged { view.say(.init(title: b.level >= 100 ? "Fully charged" : "Charging", text: b.level >= 100 ? "Plugged in" : "\(b.level)% now", mood: .happy), for: 3.5) } else { view.say(.init(title: "The charger came out", text: b.minutes == nil ? "\(b.level)% left" : "\(b.level)% left. " + s.0, mood: .wide), for: 3.5) } }
            lastSwap = now
        } else if !b.plugged, let mark = [20, 10, 5].last(where: { b.level <= $0 && a.level > $0 }) { warn(b, mark) }
    }
    func warn(_ b: BatteryState, _ mark: Int) {
        let time = b.minutes.map { "About \(NotchView.span(Forecast.about($0))) at this pace." } ?? "Plug in when you can."
        view.say(.init(title: "\(b.level)% left", text: PowerSaver.shared.on ? "Plug in when you can." : time, mood: .half, button: PowerSaver.shared.on ? nil : "Turn on Battery Saver") { [weak self] in self?.asked = true; self?.view.close(); PowerSaver.shared.set(true) }, for: 10)
    }
    private func saverChanged() {
        feed(); guard !PowerSaver.shared.busy, asked else { return }
        if PowerSaver.shared.on { asked = false; view.say(.init(title: "Battery Saver is on", text: "Your Mac will last longer now.", mood: .happy), for: 3) } else if PowerSaver.shared.error != nil { asked = false; view.say(.init(title: "Battery Saver didn’t turn on", text: "Your Mac password is needed the first time.", mood: .wide), for: 5) }
    }
    private func meetingSoon() {
        guard let m = Day.shared.next, told != m.start else { return }
        let wait = m.start.timeIntervalSinceNow; guard wait > 0, wait <= 5*60 + 20 else { return }
        told = m.start; view.say(NotchHost.note(for: m, model.battery) { [weak self] in if let u = m.link { NSWorkspace.shared.open(u) }; self?.view.close() }, for: 15)
    }
    static func note(for m: Day.Meeting, _ b: BatteryState, join: @escaping () -> Void) -> NotchView.Note {
        let wait = max(1, Int((m.start.timeIntervalSinceNow/60).rounded())), need = Int(m.end.timeIntervalSinceNow/60)
        let text = b.plugged || b.minutes.map { $0 >= need } == true ? "Your battery will last to the end." : b.minutes.map { "You need about \(NotchView.span(Forecast.about(need - $0))) more battery for this." } ?? "\(b.level)% battery left."
        let after = " in \(wait) minute\(wait == 1 ? "" : "s")"
        return .init(title: Art.fit(m.name, 440 - Art.wide(after, 22), 22, .semibold, end: true) + after, text: text, mood: .wide, button: m.link == nil ? nil : "Join", act: join)
    }
    /// Only for apps in the background that keep using a lot for minutes, and not again for three hours.
    private func hogAlert() {
        let now = ProcessInfo.processInfo.systemUptime
        guard let h = view.hog, view.focus == nil, view.mode == .idle, Energy.shared.span > 240, h.watts > 2.5, h.minutes >= 20, NSWorkspace.shared.frontmostApplication?.processIdentifier != h.pid, now - (quieted[h.name] ?? -99999) > 3*3600 else { return }
        quieted[h.name] = now
        view.say(.init(title: "\(Art.fit(h.short, 200, 22, .semibold, end: true)) is draining your battery", text: "Quit it and you get about \(NotchView.span(h.minutes)) back.", mood: .side, button: "Quit \(h.short)") { [weak self] in self?.quitHog(); self?.view.close() }, for: 10)
    }
    /// Asks the app to quit, the same as choosing Quit in its menu, so it can still ask about unsaved work.
    private func quitHog() { if let h = view.hog, let r = NSRunningApplication(processIdentifier: h.pid), r.localizedName == h.name { r.terminate() } }
    private func hogGone(_ name: String) { Energy.shared.forget(); view.hog = nil; if view.mode == .open { view.cheer() }; feed() }
}
