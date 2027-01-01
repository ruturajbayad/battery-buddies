import AppKit
import os
import Combine
import ServiceManagement
import SwiftUI

/// One animated copy of the chosen character. Only draws while it can be seen.
final class BuddyView: NSView {
    let scene: String
    var dark: () -> Bool = { false }
    var state: () -> BatteryState = { Model.shared.battery }
    var buddy: () -> String = { Model.shared.buddy }
    var fps: () -> Double = { AppDelegate.smooth }
    private var timer: Timer?, link: AnyObject?, last = 0.0, frames: Frames?
    /// Times of recent frames, for checking smoothness.
    var times: [Double] = []
    /// Return false to skip this frame (for example while the menu bar is hidden).
    var wanted: () -> Bool = { true }
    var clicksPassThrough = false
    /// Where the whole scene sits in this view. Anything outside the view is clipped.
    var artFrame: CGRect { didSet { BuddyView.still { art.frame = artFrame } } }
    let art = CALayer()
    /// Shows the same picture as `art`, so the part below the menu bar costs no extra drawing.
    let twin = CALayer()
    /// Green leaf beside the battery while Battery Saver is on.
    let leaf: CALayer = {
        let l = CALayer(), size = NSSize(width: 9, height: 9)
        l.contents = NSImage(size: size, flipped: false) { r in
            guard let i = NSImage(systemSymbolName: "leaf.fill", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 9, weight: .bold)) else { return false }
            let k = min(r.width/i.size.width, r.height/i.size.height), s = NSSize(width: i.size.width*k, height: i.size.height*k)
            i.draw(in: NSRect(x: (r.width - s.width)/2, y: (r.height - s.height)/2, width: s.width, height: s.height))
            NSColor(srgbRed: 0.24, green: 0.83, blue: 0.42, alpha: 1).set(); r.fill(using: .sourceAtop); return true
        }.layerContents(forContentsScale: 3)
        l.contentsScale = 3; l.contentsGravity = .resizeAspect; l.isHidden = true
        l.shadowOpacity = 0.35; l.shadowRadius = 0.6; l.shadowOffset = .zero
        return l
    }()
    private(set) var drawn = 0, drawnDark = false
    init(scene: String, size: CGSize) {
        self.scene = scene; artFrame = CGRect(origin: .zero, size: size)
        super.init(frame: artFrame)
        wantsLayer = true; layer?.masksToBounds = true; layer?.addSublayer(art); art.frame = artFrame; layer?.addSublayer(leaf)
    }
    static func still(_ f: () -> Void) { CATransaction.begin(); CATransaction.setDisableActions(true); f(); CATransaction.commit() }
    override func hitTest(_ p: NSPoint) -> NSView? { clicksPassThrough ? nil : super.hitTest(p) }
    required init?(coder: NSCoder) { fatalError() }
    override var mouseDownCanMoveWindow: Bool { true }
    override func viewDidMoveToWindow() { restart() }
    /// False while the screen is off.
    var awake: () -> Bool = { true }
    var skippedFrames: Int { frames?.skipped ?? 0 }
    private(set) var beatAt = 0.0, rescues = 0
    func rest() {
        timer?.invalidate(); timer = nil
        if #available(macOS 14, *) { (link as? CADisplayLink)?.invalidate() }; link = nil
    }
    /// Takes on a new speed without stopping, so plugging in or losing a percent is never seen as a hiccup.
    func retune() {
        let rate = fps()
        if #available(macOS 14, *), rate >= 10, window != nil, let l = link as? CADisplayLink { l.preferredFrameRateRange = CAFrameRateRange(minimum: Float(rate), maximum: Float(rate), preferred: Float(rate)) } else { restart() }
    }
    /// macOS can silently drop the display clock when screens sleep, wake or change. If it has gone quiet while the icon can be seen, begin again.
    func rescue() {
        guard link != nil || timer != nil, awake(), let w = window, w.occlusionState.contains(.visible), CACurrentMediaTime() - beatAt > 1 else { return }
        rescues += 1; restart()
    }
    /// For tests: what macOS does when it drops the clock.
    func dropClock() { if #available(macOS 14, *) { (link as? CADisplayLink)?.isPaused = true } }
    func restart() {
        rest(); beatAt = CACurrentMediaTime()
        guard window != nil, awake() else { return }
        let rate = fps(), gap = 1 / rate
        last = 0; frames?.last = []; tick(still: rate <= 0)
        if rate <= 0 { return } // one finished picture, then nothing at all
        // in step with the display, so frames are evenly spaced
        if #available(macOS 14, *), rate >= 10 {
            let l = displayLink(target: self, selector: #selector(step(_:)))
            l.preferredFrameRateRange = CAFrameRateRange(minimum: Float(rate), maximum: Float(rate), preferred: Float(rate))
            l.add(to: .main, forMode: .common); link = l
            return
        }
        let tm = Timer(timeInterval: gap, repeats: true) { [weak self] _ in self?.tick() }
        tm.tolerance = gap * 0.2; RunLoop.main.add(tm, forMode: .common); timer = tm
    }
    @available(macOS 14, *) @objc private func step(_ l: CADisplayLink) { tick(at: l.targetTimestamp) }
    /// `at`: when this frame reaches the screen, so movement matches the display instead of when this code happened to run.
    func tick(at shown: Double? = nil, still: Bool = false) {
        beatAt = CACurrentMediaTime()
        guard let w = window, last == 0 || (w.occlusionState.contains(.visible) && wanted()) else { return }
        let now = shown ?? CACurrentMediaTime(), dt = last == 0 ? 1/60 : max(0, min(0.2, now - last)); last = now
        let c = w.convertToScreen(convert(artFrame, to: nil)), m = NSEvent.mouseLocation
        let k = artFrame.width / Stage.size.width * w.backingScaleFactor
        if frames?.scale != k { frames = Frames(scale: k) }
        drawnDark = dark()
        guard let f = frames, let s = Stage.shared.draw(into: f, scene: scene, buddy: buddy(), dt: dt, battery: state(), dark: drawnDark, mouse: CGPoint(x: m.x - c.midX, y: c.midY - m.y), snap: still) else { return }
        BuddyView.still { art.contents = s; twin.contents = s }
        drawn += 1; times.append(now); if times.count > 400 { times.removeFirst(200) }
    }
}

final class LoginItem: ObservableObject {
    @Published var on = SMAppService.mainApp.status == .enabled
    @Published var error: String?
    func set(_ v: Bool) {
        error = nil
        do { if v { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
        catch { self.error = "Couldn’t change this: \(error.localizedDescription)" }
        on = SMAppService.mainApp.status == .enabled
    }
}

final class Overlay: NSPanel {
    init(_ v: NSView, level: NSWindow.Level, clickThrough: Bool) {
        super.init(contentRect: v.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false; backgroundColor = .clear; hasShadow = false; self.level = AppDelegate.notchOnly ? .init(level.rawValue + 1) : level; ignoresMouseEvents = clickThrough
        isMovableByWindowBackground = !clickThrough; hidesOnDeactivate = false; isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]; contentView = v
    }
    // the menu bar buddy is meant to sit over the menu bar
    override func constrainFrameRect(_ r: NSRect, to s: NSScreen?) -> NSRect { r }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private(set) var item: NSStatusItem!
    let popover = NSPopover()
    let barView = BuddyView(scene: "bar", size: CGSize(width: 65, height: 48))
    private let deskView = BuddyView(scene: "desk", size: CGSize(width: 240, height: 176))
    /// The part of the character that hangs below the menu bar.
    private(set) var hang: Overlay!
    private(set) var desk: Overlay?
    private(set) var notch: NotchHost?
    private var itemMoves: [NSObjectProtocol] = [], closedAt = 0.0
    /// One width for every character, so switching never moves the icon.
    static let slot: CGFloat = 49
    /// Size of the scene in a normal and in a short menu bar.
    static let zoom: CGFloat = 0.8, zoomShort: CGFloat = 0.58
    /// Distance from the top of the bar to the middle of the battery: always centred, like the icons beside it. FIT in app.js keeps heads inside.
    static func middle(_ height: CGFloat, _ k: CGFloat) -> CGFloat { height/2 }
    private var bag = Set<AnyCancellable>()
    private let model = Model.shared
    private var settings = ""

    /// `--notch-only`: just the notch, to try a new build beside the installed app. `--notch-live` tests it on the real screen.
    static let notchOnly = CommandLine.arguments.contains("--notch-only") || CommandLine.arguments.contains("--notch-live")
    /// `--edge-test`: only the volume and brightness slides, to try beside the installed app. It says what it notices.
    static let edgeTest = CommandLine.arguments.contains("--edge-test")
    func applicationDidFinishLaunching(_ n: Notification) {
        if AppDelegate.edgeTest { tryEdges(); return }
        // a practice copy only updates itself, with nothing to see
        if Updater.testFeed != nil { Updater.tell("opened"); Updater.shared.start(); return }
        if AppDelegate.notchOnly {
            let live = CommandLine.arguments.contains("--notch-live"); model.watchBattery(); notch = NotchHost(live ? UserDefaults(suiteName: "local.batterybuddies.test")! : model.d); notch?.place(); if live { notch?.liveTest() }; return
        }
        // The buddy is drawn inside a real menu bar item, so macOS hides, shows and slides it with the other icons.
        // New icons start at the far left, so ask once for the place just left of Wi-Fi, where Apple's battery sits. It can still be dragged with Command held.
        // macOS remembers a place for each icon name and then ignores this, which is why the name is not the old "BatteryBuddies".
        let name = "BatteryByWiFi", place = "NSStatusItem Preferred Position " + name
        if UserDefaults.standard.object(forKey: place) == nil { UserDefaults.standard.set(190.0, forKey: place) }
        item = NSStatusBar.system.statusItem(withLength: AppDelegate.slot)
        item.autosaveName = name
        item.button?.target = self; item.button?.action = #selector(toggle)
        item.button?.image = NSImage(size: NSSize(width: 20, height: 16), flipped: false) { _ in true }
        popover.behavior = .transient; popover.delegate = self; stopNicely()
        if let i = CommandLine.arguments.firstIndex(of: "--panel"), i + 1 < CommandLine.arguments.count { tryPanel(CommandLine.arguments[i+1]) }
        let rate = { [weak self] () -> Double in self?.rate ?? 30 }
        barView.fps = rate; deskView.fps = rate; for v in [barView, deskView] { v.awake = { [weak self] in self?.asleep != true } }
        let isDark = { (a: NSAppearance?) in a?.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua }
        barView.dark = { [weak self] in Model.shared.look.isDark(mac: isDark(NSApp.effectiveAppearance), bar: isDark(self?.item.button?.effectiveAppearance), fullScreen: self?.fullScreen ?? false) }
        deskView.dark = { NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua }
        barView.clicksPassThrough = true
        barView.wanted = { [weak self] in self?.barMayShow ?? true }
        item.button?.addSubview(barView)
        let below = NSView(frame: NSRect(x: 0, y: 0, width: 60, height: 12)); below.wantsLayer = true; below.layer?.masksToBounds = true
        below.layer?.addSublayer(barView.twin)
        hang = Overlay(below, level: .statusBar, clickThrough: true)
        hang.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        if let bw = item.button?.window {
            for n in [NSWindow.didMoveNotification, NSWindow.didResizeNotification, NSWindow.didChangeOcclusionStateNotification] {
                itemMoves.append(NotificationCenter.default.addObserver(forName: n, object: bw, queue: .main) { [weak self] _ in self?.place() })
            }
        }
        model.watchBattery()
        let resume = CommandLine.arguments.contains("--keep-lid") || Updater.keepsLid(.standard)
        if resume || !CommandLine.arguments.contains(where: { $0.hasPrefix("--") }) { LidAwake.shared.start(resume: resume) }
        LidAwake.shared.$on.removeDuplicates().receive(on: DispatchQueue.main).sink { [weak self] _ in self?.refresh() }.store(in: &bag)
        model.objectWillChange.receive(on: DispatchQueue.main).sink { [weak self] in self?.refresh() }.store(in: &bag)
        NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: DispatchQueue.main).sink { [weak self] _ in self?.refresh() }.store(in: &bag)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification).sink { [weak self] _ in self?.place() }.store(in: &bag)
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.activeSpaceDidChangeNotification).sink { [weak self] _ in
            // this arrives before the switch has finished, so look again as it settles
            for d in [0, 0.15, 0.3, 0.6, 1.2] { DispatchQueue.main.asyncAfter(deadline: .now() + d) { self?.place() } }
        }.store(in: &bag)
        let w = NSWorkspace.shared.notificationCenter
        w.publisher(for: NSWorkspace.screensDidSleepNotification).sink { [weak self] _ in self?.screen(off: true) }.store(in: &bag)
        w.publisher(for: NSWorkspace.screensDidWakeNotification).sink { [weak self] _ in self?.screen(off: false) }.store(in: &bag)
        for n in [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] { w.publisher(for: n).sink { [weak self] _ in self?.barView.restart(); self?.deskView.restart() }.store(in: &bag) }
        look()
        refresh(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.place() }
        // `--pace` measures how evenly frames arrive in the real menu bar, then quits
        if CommandLine.arguments.contains("--pace") { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [self] in
            barView.times = []; let t0 = clock(), n0 = barView.drawn
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [self] in
                let gaps = zip(barView.times.dropFirst(), barView.times).map { ($0 - $1)*1000 }.sorted()
                if gaps.isEmpty { print("no frames: the menu bar is hidden"); exit(2) }
                print("full-screen space \(fullScreen), menu bar showing \(barShown), overhang \(hang.isVisible)"); print(String(format: "%@: %.1f fps, gap median %.0f ms, 95%% under %.0f ms, longest %.0f ms, CPU %.1f%%", model.buddy, Double(barView.drawn - n0)/6, gaps[gaps.count/2], gaps[gaps.count*95/100], gaps.last!, Double(clock() - t0)/Double(CLOCKS_PER_SEC)/6*100)); exit(0)
            }
        } }
        // `--energy` prints the power this app uses while showing, for each animation setting
        if CommandLine.arguments.contains("--energy") { DispatchQueue.main.asyncAfter(deadline: .now() + 7) { [self] in
            let a = Usage.now(), n = barView.drawn
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [self] in
                let b = Usage.now(), s = b.time - a.time
                print(String(format: "%@ %@: %.1f fps, %.1f mW, CPU %.2f%%, %.0f wake-ups/s, bar showing %@", model.buddy, model.pace.rawValue, Double(barView.drawn - n)/s, (b.joules - a.joules)/s*1000, (b.cpu - a.cpu)/s*100, (b.wakes - a.wakes)/s, barShown && item.button!.window!.occlusionState.contains(.visible) ? "yes" : "no")); exit(0)
            }
        } }
        Updater.shared.occupied = { [weak self] in Cleaner.shared.on || self?.popover.isShown ?? false }
        if resume || !CommandLine.arguments.contains(where: { $0.hasPrefix("--") }) { Updater.shared.start() }
        // The very first time, open the panel: otherwise nothing seems to happen, as the app only lives in the menu bar.
        let d = UserDefaults.standard
        if CommandLine.arguments.count == 1, d.object(forKey: "character") == nil, !d.bool(forKey: "welcomed") {
            d.set(true, forKey: "welcomed"); DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [self] in if !popover.isShown { toggle() } }
        }
        if !CommandLine.arguments.contains(where: { $0.hasPrefix("--") && $0 != "--keep-lid" }) || CommandLine.arguments.contains("--livetest") { notch = NotchHost(model.d); notch?.place() }
        // read with: log show --last 10m --predicate 'subsystem == "batterybuddies"'
        let diary = Logger(subsystem: "batterybuddies", category: "edges"); Edges.shared.log = { diary.notice("\($0, privacy: .public)") }
        if CommandLine.arguments.contains("--livetest") { LiveTest(self).start() }
        if rehearsal { lidCost() }
        if CommandLine.arguments.contains("--pulse-test") { pulseTest() }
        if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count { snapshot(CommandLine.arguments[i+1]) }
    }
    private(set) var asleep = false
    private var lookTimer: Timer?
    /// Nothing is drawn or followed while the screen is off. With the lid closed that is all the time, so only the battery and heat check is left.
    func screen(off: Bool) {
        asleep = off; look()
        if off { barView.rest(); deskView.rest(); pointerTimer?.invalidate(); pointerTimer = nil } else { rate = wantedRate(); barView.restart(); deskView.restart(); poll(); place() }
        notch?.screen(off: off)
    }
    private func look() {
        lookTimer?.invalidate()
        let tm = Timer(timeInterval: asleep ? 10 : 2, repeats: true) { [weak self] _ in
            guard let self else { return }
            LidAwake.shared.check()
            if self.asleep { if self.rehearsal { LidAwake.rehearse() } else if CGDisplayIsAsleep(CGMainDisplayID()) == 0, !LidAwake.flag("AppleClamshellState") { self.screen(off: false) }; return } // in case the wake-up message never came
            self.updateRate(); self.place(); self.barView.rescue(); if self.desk?.isVisible == true { self.deskView.rescue() }
        }
        tm.tolerance = asleep ? 2 : 0.5; RunLoop.main.add(tm, forMode: .common); lookTimer = tm
    }
    /// `--lid-cost`: acts as if the lid were closed and prints what the app uses then.
    private let rehearsal = CommandLine.arguments.contains("--lid-cost")
    private func lidCost() {
        notch = NotchHost(model.d); notch?.place()
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [self] in screen(off: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { let a = Usage.now()
                DispatchQueue.main.asyncAfter(deadline: .now() + 40) { let b = Usage.now(), s = b.time - a.time
                    print(String(format: "lid closed: %.3f mW, CPU %.4f%%, %.2f wake-ups/s", (b.joules - a.joules)/s*1000, (b.cpu - a.cpu)/s*100, (b.wakes - a.wakes)/s)); exit(0) } } }
    }
    /// `--pulse-test`: in the real menu bar, loses the display clock, switches the "screen" off and on and changes speed. The icon must carry on each time. Never takes the focus.
    private func pulseTest() {
        setvbuf(stdout, nil, _IOLBF, 0); var bad = 0
        let at = { (s: Double, f: @escaping () -> Void) in DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f) }
        let say = { (ok: Bool, t: String) in if !ok { bad += 1 }; print(ok ? "ok  " : "FAIL", t) }
        let shows = { [self] in barShown && item.button!.window!.occlusionState.contains(.visible) }
        var n = 0
        at(3) { [self] in
            if !shows() { print("skipped: the menu bar is hidden"); exit(2) }
            n = barView.drawn
            at(2) { [self] in say(barView.drawn - n > 40, "moving: \(barView.drawn - n) frames in 2 s"); barView.dropClock(); n = barView.drawn
                at(1) { [self] in say(barView.drawn - n < 4, "clock lost: \(barView.drawn - n) frames in 1 s") }
                at(5) { [self] in n = barView.drawn
                    at(2) { [self] in say(barView.drawn - n > 40 && barView.rescues == 1, "after losing the clock: \(barView.drawn - n) frames in 2 s, rescues \(barView.rescues)"); screen(off: true); n = barView.drawn
                        at(3) { [self] in say(barView.drawn == n, "screen off: \(barView.drawn - n) frames in 3 s"); screen(off: false); n = barView.drawn
                            at(2) { [self] in say(barView.drawn - n > 40, "screen on again: \(barView.drawn - n) frames in 2 s"); barView.times = []
                                // the speed changes as it does when a charger goes in and out
                                for i in 0..<6 { at(Double(i)*0.5) { [self] in rate = i % 2 == 0 ? 60 : 30; barView.retune() } }
                                at(3) { [self] in let g = zip(barView.times.dropFirst(), barView.times).map { ($0 - $1)*1000 }; say((g.max() ?? 999) < 70 && (g.min() ?? 0) > 5, String(format: "speed changes: gaps %.0f to %.0f ms", g.min() ?? 0, g.max() ?? 0))
                                    say(barView.rescues == 1, "no needless rescues"); print("left out because surfaces were busy: \(barView.skippedFrames)"); print("Pulse: \(bad) failed"); exit(bad == 0 ? 0 : 1) } } } } } }
        }
    }
    private func tryEdges() {
        setvbuf(stdout, nil, _IOLBF, 0); let e = Edges.shared; e.log = { print(String(format: "%.2f", CACurrentMediaTime()), $0, "pointer", NSEvent.mouseLocation) }
        var was = -1
        notch = NotchHost(model.d); notch?.place()
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in if e.frames != was { was = e.frames; let u = Usage.now(); print(String(format: "touch reports %d, CPU so far %.2f s", e.frames, u.cpu)) } }
    }
    /// Never stop with the panel open. macOS would go on believing that a menu is open, and keep the menu bar on screen over every full-screen app until the Mac restarts.
    func applicationShouldTerminate(_ a: NSApplication) -> NSApplication.TerminateReply {
        guard popover.isShown else { return .terminateNow }
        popover.close(); AppDelegate.later(0.6) { a.reply(toApplicationShouldTerminate: true) }; return .terminateLater
    }
    /// A timer, not the main queue: when quitting was asked for from the main queue, that queue waits for the answer and would never deliver it.
    private static func later(_ s: Double, _ f: @escaping () -> Void) { RunLoop.main.add(Timer(timeInterval: s, repeats: false) { _ in f() }, forMode: .common) }
    private var stopped: DispatchSourceSignal?
    /// Being told to stop from outside goes the same way.
    private func stopNicely() { signal(SIGTERM, SIG_IGN); let s = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main); s.setEventHandler { AppDelegate.later(0) { NSApp.terminate(nil) } }; s.resume(); stopped = s }
    /// `--panel quit|queue|close|hold` opens the panel, then does that, to check it leaves nothing behind.
    private func tryPanel(_ how: String) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self.toggle() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { print("panel open: \(self.popover.isShown)"); fflush(stdout); if how == "quit" { AppDelegate.later(0) { NSApp.terminate(nil) } } else if how == "queue" { NSApp.terminate(nil) } else if how == "close" { self.popover.performClose(nil) } }
    }
    func applicationWillTerminate(_ n: Notification) { if Updater.testFeed != nil || AppDelegate.edgeTest || AppDelegate.notchOnly { return }; LidAwake.shared.quit() }
    private func refresh() {
        let saving = ProcessInfo.processInfo.isLowPowerModeEnabled
        item.button?.toolTip = "\(model.buddy): \(model.battery.level)% – \(model.battery.statusLine)" + (saving ? "\nBattery Saver is on" : "") + (LidAwake.shared.on ? "\nStays on with the lid closed" : "")
        item.button?.setAccessibilityLabel("Battery \(model.battery.level) percent, \(model.battery.statusLine)" + (saving ? ", Battery Saver on" : "") + (LidAwake.shared.on ? ", stays on with the lid closed" : ""))
        BuddyView.still { barView.leaf.isHidden = !saving }
        let b = model.battery, s = "\(model.buddy)\(model.pauseLow)\(model.pace)\(model.look)\(saving)\(b.level)\(b.plugged)\(b.charging)\(model.desktop)"
        if s != settings { settings = s; livelyUntil = CACurrentMediaTime() + 5; rate = wantedRate(); barView.retune(); deskView.retune(); poll() }
        if model.desktop {
            if desk == nil {
                let w = Overlay(deskView, level: .floating, clickThrough: false)
                if let f = NSScreen.main?.visibleFrame { w.setFrameOrigin(NSPoint(x: f.maxX - 260, y: f.minY + 20)) }
                w.setFrameAutosaveName("DesktopBuddy2"); desk = w
            }
            desk?.orderFrontRegardless()
        } else { desk?.orderOut(nil) }
        place()
    }
    static var smooth: Double { ProcessInfo.processInfo.isLowPowerModeEnabled ? 30 : 60 }
    private(set) var rate = 30.0
    private var livelyUntil = 0.0, pointerTimer: Timer?, away = false
    private func wantedRate() -> Double {
        let measuring = CommandLine.arguments.contains("--pace") || CommandLine.arguments.contains("--energy")
        away = !measuring && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) > model.pace.patience
        return model.pace.rate(plugged: model.battery.plugged, saving: ProcessInfo.processInfo.isLowPowerModeEnabled, pauseWhenSaving: model.pauseLow, away: away, lively: CACurrentMediaTime() < livelyUntil)
    }
    /// Picks the speed again. Views only restart when it changes.
    private func updateRate() {
        if asleep { return }
        let r = wantedRate()
        if r != rate { rate = r; barView.retune(); deskView.retune() }
        else if r == 0 { for v in [barView, deskView] where v.drawnDark != v.dark() { v.restart() } } // a still picture must follow light and dark too
        poll()
    }
    /// While the picture is allowed to be still, look twice a second whether the pointer has come near. Costs almost nothing.
    private func poll() {
        let needed = away || model.pace == .lowest || (model.pauseLow && ProcessInfo.processInfo.isLowPowerModeEnabled)
        if !needed || asleep { pointerTimer?.invalidate(); pointerTimer = nil; return }
        if pointerTimer != nil { return }
        let tm = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self else { return }
            let m = NSEvent.mouseLocation, top = (self.item.button?.window?.screen ?? NSScreen.main)?.frame.maxY ?? 0
            if !self.away, m.y > top - 60 || self.popover.isShown || self.desk?.isVisible == true && self.desk!.frame.contains(m) { self.livelyUntil = CACurrentMediaTime() + 3 }
            self.updateRate()
        }
        tm.tolerance = 0.15; RunLoop.main.add(tm, forMode: .common); pointerTimer = tm
    }
    private var fullScreen = false, barShown = true, looked = 0.0
    /// Full-screen apps can hide the menu bar until the pointer reaches the top: don't draw at full speed while it is hidden.
    private var barMayShow: Bool {
        let now = CACurrentMediaTime()
        guard fullScreen, let s = item.button?.window?.screen ?? NSScreen.main else { return true }
        if now - looked > 0.2 { looked = now; if Spaces.barShows(s) != barShown { place() } }
        skipped += 1
        return barShown || NSEvent.mouseLocation.y > s.frame.maxY - 80 || skipped % 20 == 0
    }
    private var skipped = 0

    /// Lines the battery up with the middle of the bar, like the icons beside it, and puts the overhang right below.
    func place() {
        guard hang != nil, let b = item.button, let bw = b.window, bw.frame.width > 1, bw.frame.height > 1, let s = bw.screen ?? NSScreen.main else { return }
        fullScreen = Spaces.isFullScreen(s); barShown = Spaces.barShows(s)
        let W = bw.frame.width, H = bw.frame.height, k = H >= 30 ? AppDelegate.zoom : AppDelegate.zoomShort
        let size = CGSize(width: Stage.size.width * k, height: Stage.size.height * k)
        let drop = AppDelegate.middle(H, k) - H/2
        let snap = { (v: CGFloat) in (v * bw.backingScaleFactor).rounded() / bw.backingScaleFactor }
        // scene x 46 is the middle of the battery plus a little room for whoever hangs off its end
        let art = CGRect(x: snap(W/2 - 46*k), y: snap(H/2 - drop + 29*k - size.height), width: size.width, height: size.height)
        let whole = b.convert(CGRect(x: 0, y: 0, width: W, height: H), from: nil)
        let resized = barView.artFrame.size != art.size
        if barView.frame != whole { barView.frame = whole }
        if barView.artFrame != art { barView.artFrame = art }
        let leaf = CGRect(x: 3, y: snap(art.maxY - 29*k - 4.5), width: 9, height: 9)
        if barView.leaf.frame != leaf { BuddyView.still { barView.leaf.frame = leaf } }
        let depth = max(1, -art.minY), under = NSRect(x: bw.frame.minX, y: bw.frame.minY - depth, width: W, height: depth)
        if hang.frame != under { hang.setFrame(under, display: false) }
        let twin = CGRect(x: art.minX, y: 0, width: size.width, height: size.height)
        if barView.twin.frame != twin { BuddyView.still { barView.twin.frame = twin } }
        let show = item.isVisible && barShown && bw.occlusionState.contains(.visible)
        if show != hang.isVisible { if show { hang.alphaValue = 0; hang.orderFrontRegardless(); NSAnimationContext.runAnimationGroup { $0.duration = 0.15; hang.animator().alphaValue = 1 } } else { hang.orderOut(nil) } }
        if resized { barView.restart() }
    }
    @objc func toggle() {
        guard let b = item.button else { return }
        // clicking the icon while the panel is open already closed it: don't open it again
        if ProcessInfo.processInfo.systemUptime - closedAt < 0.3 { return }
        if popover.isShown { popover.performClose(nil) } else {
            // The panel only exists while it is open.
            let host = NSHostingController(rootView: Panel(page: CommandLine.arguments.contains("--settings") ? .settings : .characters)); host.sizingOptions = .preferredContentSize
            popover.contentViewController = host
            NSApp.activate(ignoringOtherApps: true); popover.show(relativeTo: b.bounds, of: b, preferredEdge: .minY) }
    }
    func popoverDidClose(_ n: Notification) { closedAt = ProcessInfo.processInfo.systemUptime; popover.contentViewController = nil; Panel.thumbs = [:]; DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in if self?.popover.isShown == false { Stage.shared.tidy() } } }
    /// `--snapshot out.png` saves the open panel to a file, for checking the layout.
    private func snapshot(_ path: String) {
        if CommandLine.arguments.contains("--light") { popover.appearance = NSAppearance(named: .aqua) } else if CommandLine.arguments.contains("--dark") { popover.appearance = NSAppearance(named: .darkAqua) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self.toggle() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            print("item \(self.item.button?.window?.frame ?? .zero) overhang \(self.hang.frame) shown \(self.hang.isVisible) dark \(self.barView.dark()) desktop \(self.desk?.frame ?? .zero)")
            if let v = self.popover.contentViewController?.view, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
                // the panel's own background is see-through, so put a plain one behind it
                v.effectiveAppearance.performAsCurrentDrawingAppearance {
                    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); NSColor.windowBackgroundColor.setFill(); v.bounds.fill(); NSGraphicsContext.restoreGraphicsState()
                }
                v.cacheDisplay(in: v.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            }
            NSApp.terminate(nil)
        }
    }
}
