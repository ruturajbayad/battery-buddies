import AppKit
import IOKit.ps

enum Mood { case calm, happy, worried }

struct BatteryState: Equatable {
    var level = 100          // 0...100
    var plugged = false
    var charging = false
    var minutes: Int? = nil  // to empty, or to full while charging
    var present = true

    var mood: Mood {
        if charging { return .happy }
        if level <= 20 && !plugged { return .worried }
        return .calm
    }
    var statusLine: String {
        if !present { return "No battery found – running on power" }
        let time = minutes.map { m -> String in let n = charging ? m : Forecast.about(m); return "\(n / 60)h \(n % 60)m" }
        if charging { return time.map { "Charging · \($0) until full" } ?? "Charging" }
        if plugged { return level >= 100 ? "Fully charged" : "Plugged in, not charging" }
        return time.map { "\($0) left" } ?? "On battery"
    }

    static func read() -> BatteryState {
        var s = BatteryState()
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            s.present = false; s.plugged = true; return s
        }
        for src in list {
            guard let d = IOPSGetPowerSourceDescription(blob, src)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType else { continue }
            let cur = d[kIOPSCurrentCapacityKey] as? Int ?? 0
            let top = max(1, d[kIOPSMaxCapacityKey] as? Int ?? 100)
            s.level = min(100, max(0, cur * 100 / top))
            s.plugged = d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            s.charging = d[kIOPSIsChargingKey] as? Bool ?? false
            let m = d[s.charging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int ?? -1
            s.minutes = m > 0 ? m : nil
            return s
        }
        s.present = false; s.plugged = true
        return s
    }
}

/// Chargers and macOS's own battery care can switch charging off and on for moments. Without this the character would jump between two moods.
struct Steady {
    static let wait = 20.0
    private var since: Double?
    /// Keeps "charging" until it has really been off for a while. Pulling the cable or a full battery shows at once.
    mutating func settle(_ s: BatteryState, after old: BatteryState, now: Double) -> BatteryState {
        guard s.plugged, old.plugged, old.charging, !s.charging, s.level < 100 else { since = nil; return s }
        let t = since ?? now; since = t
        if now - t >= Steady.wait { since = nil; return s }
        var k = s; k.charging = true; k.minutes = old.minutes; return k
    }
    var waiting: Bool { since != nil }
}

/// Shared app state: battery, chosen character and preferences.
/// Which version of the menu bar character to draw.
enum Look: String, CaseIterable {
    case auto = "Auto", light = "Light", dark = "Dark"
    /// Auto follows the Mac's light or dark mode. In full screen the bar has its own colour (usually black), so it follows the bar.
    func isDark(mac: Bool, bar: Bool, fullScreen: Bool) -> Bool {
        switch self { case .auto: return fullScreen ? bar : mac; case .light: return false; case .dark: return true }
    }
}

final class Model: ObservableObject {
    static let shared = Model()
    // tests never save over real settings
    let d = CommandLine.arguments.contains(where: { ["--livetest", "--notch-live"].contains($0) }) ? UserDefaults(suiteName: "local.batterybuddies.test")! : .standard
    @Published var battery = BatteryState.read()
    @Published var buddy: String { didSet { d.set(buddy, forKey: "character") } }
    @Published var desktop: Bool { didSet { d.set(desktop, forKey: "desktop") } }
    @Published var look: Look { didSet { d.set(look.rawValue, forKey: "look") } }
    @Published var pace: Pace { didSet { d.set(pace.rawValue, forKey: "pace") } }
    /// The eyes, tail and pocket around the notch.
    @Published var notch: Bool { didSet { d.set(notch, forKey: "notch") } }
    /// One finger along the edges of the trackpad: volume on the right, brightness on the left.
    @Published var edges: Bool { didSet { d.set(edges, forKey: "edges") } }
    @Published var pauseLow: Bool { didSet { d.set(pauseLow, forKey: "pauseInLowPower") } }

    private init() {
        let saved = d.string(forKey: "character") ?? ""
        buddy = Stage.shared.buddies.contains { $0.name == saved } ? saved : "Biscuit"
        desktop = d.bool(forKey: "desktop")
        look = Look(rawValue: d.string(forKey: "look") ?? "") ?? .auto
        pace = CommandLine.arguments.contains("--livetest") ? .smooth : Pace(rawValue: d.string(forKey: "pace") ?? "") ?? .balanced
        pauseLow = d.bool(forKey: "pauseInLowPower")
        edges = AppDelegate.edgeTest || d.bool(forKey: "edges")
        notch = d.object(forKey: "notch") as? Bool ?? true
    }
    func watchBattery() {
        let src = IOPSNotificationCreateRunLoopSource({ _ in
            DispatchQueue.main.async {
                Model.shared.lookAgain()
            }
        }, nil).takeRetainedValue()
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        lookAgain()
        let t = Timer(timeInterval: 60, repeats: true) { _ in Model.shared.lookAgain() }; t.tolerance = 10; RunLoop.main.add(t, forMode: .common)
        NotificationCenter.default.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { _ in Model.shared.lookAgain() }
    }
    private var steady = Steady()
    func lookAgain() {
        let was = steady.waiting
        var s = steady.settle(BatteryState.read(), after: battery, now: ProcessInfo.processInfo.systemUptime)
        if steady.waiting, !was { DispatchQueue.main.asyncAfter(deadline: .now() + Steady.wait + 0.5) { [weak self] in self?.lookAgain() } }
        if !s.charging { s.minutes = Forecast.shared.minutes(s, s.plugged ? nil : Forecast.now(), saving: ProcessInfo.processInfo.isLowPowerModeEnabled) }
        if s != battery { battery = s }
    }
}
