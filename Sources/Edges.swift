import AppKit
import AudioToolbox
import CoreAudio

/// Decides whether one finger is sliding along the very left or right edge of the trackpad. All sizes in millimetres, y grows away from you.
struct EdgeSlide {
    enum Side { case left, right }
    /// `long` and `wide` are how big the touch is. A fingertip is about 7 to 10, a flat thumb up to 13; a palm is bigger.
    struct Finger { var id: Int32, x: CGFloat, y: CGFloat, long: CGFloat = 8, wide: CGFloat = 7.5; var palm: Bool { long > 14 || wide > 10.5 } }
    /// `undo` takes back what was changed: it turned out to be a palm.
    enum Event: Equatable { case begin(Side), move(CGFloat), undo, end }
    /// How close to the edge the finger must land, how far in it may drift, and how far you slide for the whole range.
    static let strip: CGFloat = 8, drift: CGFloat = 16, travel: CGFloat = 62
    /// Hands rest on the corners near you. A slide has to cover `start` within `quick` seconds, and a touch that lies still for `rest` seconds is not one.
    static let corner: CGFloat = 8, start: CGFloat = 4, quick = 0.6, rest = 1.2
    private enum State { case ready, landed(Side, Finger, Double), sliding(Side, Finger, Double), ignored }
    private var state = State.ready, trail: [(t: Double, y: CGFloat)] = [], clock = 0.0
    /// True from the first small move up or down, when the pointer should already stay where it is.
    private(set) var holding = false
    var sliding: Bool { if case .sliding = state { return true }; return false }

    /// `landing` is asked once, as a finger comes down in a strip. Say no to leave this touch alone. `typing` ends a slide at once.
    mutating func feed(_ f: [Finger], width: CGFloat, at time: Double? = nil, typing: Bool = false, landing: () -> Bool = { true }) -> [Event] {
        clock = time ?? clock + 0.01; let t = clock
        func give(up s: State, undo: Bool = false) -> [Event] { defer { state = s; holding = false; trail = [] }; if case let .sliding(_, _, since) = state { return undo && t - since < 1 ? [.undo, .end] : [.end] }; return [] }
        if f.isEmpty { return give(up: .ready) }
        if typing || f.contains(where: \.palm) { return give(up: .ignored, undo: true) }
        // a second finger means scrolling, zooming or a swipe
        guard f.count == 1 else { return give(up: .ignored, undo: true) }
        let p = f[0]
        switch state {
        case .ignored: return []
        case .ready:
            let side: Side? = p.x < EdgeSlide.strip ? .left : p.x > width - EdgeSlide.strip ? .right : nil
            state = side != nil && p.y > EdgeSlide.corner && landing() ? .landed(side!, p, t) : .ignored; trail = [(t, p.y)]; return []
        case let .landed(side, from, since):
            let x = abs(p.x - from.x), y = abs(p.y - from.y); if p.id != from.id || x > 2.5 && x*2 > y || t - since > EdgeSlide.rest { return give(up: .ignored) }
            if y > 0.6, y > x*2 { holding = true }
            trail.append((t, p.y)); trail.removeAll { t - $0.t > EdgeSlide.quick }
            if abs(p.y - trail[0].y) > EdgeSlide.start, y > x*2 { state = .sliding(side, p, t); trail = []; return [.begin(side)] }
            return []
        case let .sliding(side, from, since):
            if p.id != from.id || (side == .left ? p.x : width - p.x) > EdgeSlide.drift { return give(up: .ignored) }
            let y = p.y - from.y; if abs(y) < 0.05 { return [] }
            state = .sliding(side, p, since); return [.move(y/EdgeSlide.travel)]
        }
    }
}

/// A level from 0 to 1 with sixteen steps you can feel, the same steps as the keys on the keyboard.
struct Steps {
    static let count = 16
    enum Tick { case step, limit }
    private(set) var value: CGFloat, at: Int; let least: CGFloat
    init(_ v: CGFloat, least: CGFloat = 0) { value = min(1, max(least, v)); at = Int((value*CGFloat(Steps.count)).rounded()); self.least = least }
    mutating func move(_ d: CGFloat) -> Tick? {
        let was = value; value = min(1, max(least, value + d)); let p = value*CGFloat(Steps.count)
        if value != was, value == 1 || value == least { at = Int(p.rounded()); return .limit }
        // a little past the middle, so a resting finger never makes it chatter
        if abs(p - CGFloat(at)) > 0.6 { at = Int(p.rounded()); return .step }
        return nil
    }
}

/// The volume of whatever is playing the sound now.
enum Volume {
    private static var device: AudioDeviceID? {
        var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: 0), d = AudioDeviceID(0), n = UInt32(4)
        return AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &n, &d) == noErr && d != 0 ? d : nil
    }
    private static var main: AudioObjectPropertyAddress { .init(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume, mScope: kAudioDevicePropertyScopeOutput, mElement: 0) }
    private static var mute: AudioObjectPropertyAddress { .init(mSelector: kAudioDevicePropertyMute, mScope: kAudioDevicePropertyScopeOutput, mElement: 0) }
    /// nil when it can't be changed from the Mac, as with many screens on HDMI.
    static var now: CGFloat? {
        guard let d = device else { return nil }; var a = main, v = Float(0), n = UInt32(4), can = DarwinBoolean(false)
        guard AudioObjectIsPropertySettable(d, &a, &can) == noErr, can.boolValue, AudioObjectGetPropertyData(d, &a, 0, nil, &n, &v) == noErr else { return nil }
        var m = mute, off = UInt32(0); n = 4; if AudioObjectHasProperty(d, &m), AudioObjectGetPropertyData(d, &m, 0, nil, &n, &off) == noErr, off == 1 { return 0 }
        return CGFloat(v)
    }
    static func set(_ x: CGFloat) {
        guard let d = device else { return }; var a = main, v = Float(x); AudioObjectSetPropertyData(d, &a, 0, nil, 4, &v)
        var m = mute, off = UInt32(x < 0.004 ? 1 : 0), was = UInt32(0), n = UInt32(4)
        if AudioObjectHasProperty(d, &m), AudioObjectGetPropertyData(d, &m, 0, nil, &n, &was) == noErr, was != off { AudioObjectSetPropertyData(d, &m, 0, nil, 4, &off) }
    }
}

/// The brightness of the Mac's own screen.
enum Brightness {
    private static let lib = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
    private static let get = dlsym(lib, "DisplayServicesGetBrightness").map { unsafeBitCast($0, to: (@convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32).self) }
    private static let put = dlsym(lib, "DisplayServicesSetBrightness").map { unsafeBitCast($0, to: (@convention(c) (UInt32, Float) -> Int32).self) }
    private static var screen: CGDirectDisplayID? { var l = [CGDirectDisplayID](repeating: 0, count: 16), n = UInt32(0); CGGetActiveDisplayList(16, &l, &n); return l.prefix(Int(n)).first { CGDisplayIsBuiltin($0) != 0 } }
    static var now: CGFloat? { var v = Float(0); guard let s = screen, put != nil, get?(s, &v) == 0 else { return nil }; return CGFloat(v) }
    static func set(_ x: CGFloat) { if let s = screen { _ = put?(s, Float(x)) } }
}

/// Reads the trackpad and turns slides along its edges into volume and brightness. macOS has no public way to know where on
/// the trackpad fingers are, so every call is looked up first: if Apple removes one, this simply does nothing.
final class Edges {
    enum Kind { case volume, brightness }
    static let shared = Edges()
    /// Shows the level. Called on the main thread.
    var show: (Kind, CGFloat) -> Void = { _, _ in }
    var log: ((String) -> Void)?
    private(set) var on = false, frames = 0; private var told = false

    private static let lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)
    private static func f<T>(_ n: String, _ t: T.Type) -> T? { dlsym(lib, n).map { unsafeBitCast($0, to: t) } }
    typealias Frame = @convention(c) (UnsafeMutableRawPointer, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
    private typealias Hook = @convention(c) (UnsafeRawPointer, Frame) -> Void
    private let list = f("MTDeviceCreateList", (@convention(c) () -> Unmanaged<CFArray>?).self), hook = f("MTRegisterContactFrameCallback", Hook.self), unhook = f("MTUnregisterContactFrameCallback", Hook.self)
    private let begin = f("MTDeviceStart", (@convention(c) (UnsafeRawPointer, Int32) -> Int32).self), stopIt = f("MTDeviceStop", (@convention(c) (UnsafeRawPointer) -> Int32).self)
    private let measure = f("MTDeviceGetSensorSurfaceDimensions", (@convention(c) (UnsafeRawPointer, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32).self)
    private let ident = f("MTDeviceGetDeviceID", (@convention(c) (UnsafeRawPointer, UnsafeMutablePointer<UInt64>) -> Int32).self)
    private let motor = f("MTActuatorCreateFromDeviceID", (@convention(c) (UInt64) -> Unmanaged<CFTypeRef>?).self), openMotor = f("MTActuatorOpen", (@convention(c) (CFTypeRef) -> Int32).self), closeMotor = f("MTActuatorClose", (@convention(c) (CFTypeRef) -> Int32).self)
    private let buzz = f("MTActuatorActuate", (@convention(c) (CFTypeRef, Int32, UInt32, Float, Float) -> Int32).self)

    private struct Pad { var width: CGFloat, height: CGFloat, slide = EdgeSlide(), motor: CFTypeRef? }
    private var pads: [UnsafeRawPointer: Pad] = [:], devices: CFArray?, watch: [NSObjectProtocol] = [], port: IONotificationPortRef?, found: io_iterator_t = 0
    private let lock = NSLock(), work = DispatchQueue(label: "edges.level", qos: .userInteractive)

    func set(_ want: Bool) { if want { start() } else { stop() } }
    private func start() {
        guard !on, list != nil, hook != nil, unhook != nil, begin != nil, stopIt != nil, measure != nil else { return }; on = true; connect()
        // the trackpad has to be asked again after sleep, and when one is connected
        let w = NSWorkspace.shared.notificationCenter
        watch = [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification].map { w.addObserver(forName: $0, object: nil, queue: .main) { [weak self] _ in self?.again(1) } }
        guard let p = IONotificationPortCreate(kIOMainPortDefault) else { return }; port = p; IONotificationPortSetDispatchQueue(p, .main)
        IOServiceAddMatchingNotification(p, kIOFirstMatchNotification, IOServiceMatching("AppleMultitouchDevice"), { _, i in Edges.drain(i); Edges.shared.again(1) }, nil, &found); Edges.drain(found)
    }
    private static func drain(_ i: io_iterator_t) { while case let s = IOIteratorNext(i), s != 0 { IOObjectRelease(s) } }
    private func stop() {
        guard on else { return }; on = false; disconnect(); finish()
        for o in watch { NSWorkspace.shared.notificationCenter.removeObserver(o) }; watch = []
        if found != 0 { IOObjectRelease(found); found = 0 }; if let p = port { IONotificationPortDestroy(p); port = nil }
    }
    private func again(_ s: Double) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { [weak self] in guard let self, self.on else { return }; self.disconnect(); self.connect() } }
    private func connect() {
        guard let a = list?()?.takeRetainedValue() else { return }; devices = a
        for i in 0..<CFArrayGetCount(a) {
            guard let d = CFArrayGetValueAtIndex(a, i) else { continue }; var w = Int32(0), h = Int32(0); _ = measure!(d, &w, &h)
            guard w > 9000 else { continue } // a Magic Mouse is much narrower than any trackpad
            var id = UInt64(0), m: CFTypeRef?; if ident?(d, &id) == 0, let made = motor?(id)?.takeRetainedValue(), openMotor?(made) == 0 { m = made }
            lock.lock(); pads[d] = Pad(width: CGFloat(w)/100, height: CGFloat(h)/100, motor: m); lock.unlock()
            hook!(d, Edges.heard); let r = begin!(d, 0); log?("trackpad \(w/100)×\(h/100) mm, started \(r == 0), vibration \(m != nil)")
        }
    }
    private func disconnect() {
        lock.lock(); let all = pads; pads = [:]; pin(false); lock.unlock()
        for (d, p) in all { unhook!(d, Edges.heard); _ = stopIt!(d); if let m = p.motor { _ = closeMotor?(m) } }; devices = nil
    }
    /// Comes from the trackpad's own thread for every touch, so it does as little as possible unless a finger is at an edge.
    private static let heard: Frame = { d, t, n, time, _ in Edges.shared.touch(UnsafeRawPointer(d), t, Int(n), time); return 0 }
    private func touch(_ d: UnsafeRawPointer, _ t: UnsafeMutableRawPointer?, _ n: Int, _ time: Double) {
        lock.lock(); defer { lock.unlock() }; frames += 1
        guard var p = pads[d] else { return }; var f: [EdgeSlide.Finger] = []
        // one touch is 96 bytes: its number at 16, state at 20 (3 and 4 are on the glass), place at 32 and 36 from 0 to 1, length and width in mm at 60 and 64
        if let t { for i in 0..<min(n, 11) { let b = t + i*96, s = b.load(fromByteOffset: 20, as: Int32.self); if s == 3 || s == 4 { f.append(.init(id: b.load(fromByteOffset: 16, as: Int32.self), x: CGFloat(b.load(fromByteOffset: 32, as: Float.self))*p.width, y: CGFloat(b.load(fromByteOffset: 36, as: Float.self))*p.height, long: CGFloat(b.load(fromByteOffset: 60, as: Float.self)), wide: CGFloat(b.load(fromByteOffset: 64, as: Float.self)))) } } }
        if !told, let a = f.first { told = true; let s = String(format: "first touch at %.0f, %.0f mm", a.x, a.y); DispatchQueue.main.async { [weak self] in self?.log?(s) } }
        let out = p.slide.feed(f, width: p.width, at: time, typing: p.slide.holding && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) < 0.3) {
            guard CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) > 1, !CGEventSource.buttonState(.combinedSessionState, button: .left) else { return false }
            spot = CGEvent(source: nil)?.location; useless = false; return true
        }
        pads[d] = p; pin(p.slide.holding && !useless); if out.isEmpty { return }
        let m = p.motor; DispatchQueue.main.async { [weak self] in for e in out { self?.take(e, m) } }
    }
    /// One finger also moves the pointer. macOS only lets the app in front switch that off, so the pointer is put back where the
    /// finger came down on every report from the trackpad; each time also makes macOS ignore its movement for a moment.
    private var spot: CGPoint?, pinned = false, useless = false, strayed: CGFloat = 0
    /// Only tests change these.
    var put: (CGPoint) -> Void = { CGWarpMouseCursorPosition($0) }, free: () -> Void = { CGAssociateMouseAndMouseCursorPosition(1) }
    func pin(_ on: Bool) {
        if on, let s = spot {
            if pinned, let c = CGEvent(source: nil)?.location { strayed = max(strayed, hypot(c.x - s.x, c.y - s.y)) } else { strayed = 0 }
            pinned = true; put(s)
        } else if pinned { pinned = false; free() } // the pointer answers again at once
    }

    // MARK: what a slide does
    private var kind: Kind?, steps = Steps(0), first: CGFloat = 0, last = 0.0, pending: CGFloat?
    /// Only tests change these.
    var read: (Kind) -> CGFloat? = { $0 == .volume ? Volume.now : Brightness.now }, write: (Kind, CGFloat) -> Void = { $0 == .volume ? Volume.set($1) : Brightness.set($1) }
    func take(_ e: EdgeSlide.Event, _ m: CFTypeRef? = nil) {
        switch e {
        case let .begin(s):
            let k: Kind = s == .right ? .volume : .brightness; guard let v = read(k) else { log?("\(k) can’t be changed"); kind = nil; lock.lock(); useless = true; pin(false); lock.unlock(); return }
            // never so dark that you can't see what you are doing
            kind = k; first = v; steps = Steps(v, least: k == .brightness ? 0.03 : 0); log?("\(k) starts at \(Int(v*100))%"); show(k, steps.value)
        case let .move(d):
            guard let k = kind else { return }; let was = steps.value, tick = steps.move(d); if steps.value != was { apply(k, steps.value) }
            show(k, steps.value); if let t = tick { feel(t, m) }
        case .undo: if let k = kind { log?("\(k): not a finger, taken back"); steps = Steps(first, least: steps.least); apply(k, first); show(k, first) }
        case .end: finish()
        }
    }
    private func finish() { if let k = kind { lock.lock(); let far = strayed; lock.unlock(); log?("\(k) ends at \(Int(steps.value*100))%, pointer strayed \(Int(far)) points at most") }; kind = nil }
    /// Some speakers answer slowly, so only the newest level is sent.
    private func apply(_ k: Kind, _ v: CGFloat) {
        let busy = pending != nil; pending = v; if busy { return }
        work.async { [weak self] in guard let self else { return }; let v = DispatchQueue.main.sync { () -> CGFloat? in defer { self.pending = nil }; return self.pending }; if let v { self.write(k, v) } }
    }
    private func feel(_ t: Steps.Tick, _ m: CFTypeRef?) {
        let now = CACurrentMediaTime(); if t == .step, now - last < 0.03 { return }; last = now
        if let m, buzz?(m, t == .limit ? 4 : 3, 0, 0, 0) == 0 { return }
        NSHapticFeedbackManager.defaultPerformer.perform(t == .limit ? .levelChange : .alignment, performanceTime: .now)
    }
}
