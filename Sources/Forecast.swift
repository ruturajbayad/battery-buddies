import AppKit
import IOKit

/// How long the battery will really last. macOS mostly looks at this very moment, so its answer jumps with every busy minute.
/// This one measures the charge that actually left the battery over about the last hour, mixed with how you usually use this Mac.
final class Forecast {
    static let shared = Forecast(CommandLine.arguments.contains(where: { $0.hasPrefix("--") && $0 != "--keep-lid" && $0 != "--notch-only" }) ? UserDefaults(suiteName: "local.batterybuddies.test")! : .standard)
    struct Sample { var charge: Double, full: Double, awake: Double, wall: Double } // mAh, mAh, seconds the Mac was awake, seconds
    /// Seconds: how far back it looks, how much your usual use counts, and how slowly "usual" changes.
    static let memory = 3600.0, lately = 1200.0, trust = 1200.0, habit = 8*3600.0
    private let d: UserDefaults
    private var last: Sample?, used = 0.0, time = 0.0, fresh = 0.0, freshTime = 0.0, saving: Bool?, usual: [String: Double], end: Double?
    /// mAh a second, averaged. Nil until there is something to go on.
    private(set) var rate: Double?

    init(_ d: UserDefaults) {
        self.d = d; usual = d.dictionary(forKey: "usualUse") as? [String: Double] ?? [:]
        // carry on after an update or a restart of the app
        if let s = d.array(forKey: "recentUse") as? [Double], s.count == 5, abs(Date().timeIntervalSince1970 - s[2]) < 1800, s[1] > 0 { used = s[0]; time = s[1]; fresh = s[3]; freshTime = s[4] }
    }
    static func now() -> Sample? {
        let s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery")); guard s != 0 else { return nil }
        defer { IOObjectRelease(s) }
        let get = { (k: String) in IORegistryEntryCreateCFProperty(s, k as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() }
        let more = get("BatteryData") as? [String: Any], n = { (k: String) in ((get(k) ?? more?[k] as AnyObject?) as? NSNumber)?.doubleValue }
        guard let c = n("AppleRawCurrentCapacity"), let f = n("AppleRawMaxCapacity"), c > 0, f > 500, c <= f*1.1 else { return nil }
        return Sample(charge: c, full: f, awake: ProcessInfo.processInfo.systemUptime, wall: Date().timeIntervalSince1970)
    }
    /// Minutes left, or macOS's own answer when there is nothing better. Call it about once a minute; more often does no harm.
    func minutes(_ b: BatteryState, _ s: Sample?, saving mode: Bool) -> Int? {
        guard b.present, !b.plugged, let s else { last = nil; used = 0; time = 0; fresh = 0; freshTime = 0; end = nil; rate = nil; return b.minutes }
        let key = mode ? "saver" : "normal"
        if let was = saving, was != mode { used *= 0.2; time *= 0.2; fresh *= 0.2; freshTime *= 0.2; end = nil } // Battery Saver changes the pace at once
        saving = mode
        if let l = last {
            let dt = s.awake - l.awake, gone = l.charge - s.charge
            if s.wall - l.wall - dt > 30 || dt > 900 || gone < 0 { last = s } // slept in between, or the battery corrected itself
            else if dt >= 50 {
                let f = exp(-dt/Forecast.memory), r = gone/dt; used = used*f + gone; time = time*f + dt; last = s
                let g = exp(-dt/Forecast.lately); fresh = fresh*g + gone; freshTime = freshTime*g + dt
                if let u = usual[key] { usual[key] = u + (r - u)*(1 - exp(-dt/Forecast.habit)) } else if time > 1200 { usual[key] = used/time }
                d.set(usual, forKey: "usualUse"); d.set([used, time, s.wall, fresh, freshTime], forKey: "recentUse")
            }
        } else { last = s }
        // the last few percent can't be used: the Mac goes to sleep first
        let left = max(0, s.charge - s.full*0.02), base = usual[key] ?? b.minutes.map { left/(Double(max(1, $0))*60) }
        guard let base, base > 0 else { return b.minutes }
        // the last hour, plus the last twenty minutes so that a real change of pace shows sooner
        let hour = (used + base*Forecast.trust)/(time + Forecast.trust), now = (fresh + base*Forecast.trust/3)/(freshTime + Forecast.trust/3)
        let r = max(s.full/(40*3600), hour*0.6 + now*0.4); rate = r
        // keep the promised time until it is clearly wrong, so the number doesn't twitch
        let new = s.wall + left/r, room = max(600, (new - s.wall)*0.06)
        if let e = end, abs(e - new) < room, e > s.wall { return max(1, Int(((e - s.wall)/60).rounded())) }
        end = new; return max(1, Int((left/r/60).rounded()))
    }
    /// How much of a full charge goes in an hour, and over how many minutes that was measured. Nil until it has measured for ten minutes.
    var pace: (percent: Double, minutes: Int)? {
        guard let r = rate, let f = last?.full, f > 0, time >= 600 else { return nil }
        return (r*3600/f*100, min(60, Int((time/60/5).rounded())*5))
    }
    /// What people read when they ask where the time comes from.
    func story(_ b: BatteryState) -> [String] {
        if b.plugged { return ["The time until your battery is full comes from macOS.", "Charging slows down near the end, so the last part can take longer than it says."] }
        let first = pace.map { p in "You’re using about \(p.percent < 1 ? "1" : String(Int(p.percent.rounded())))% an hour, measured over about the last \(p.minutes == 60 ? "hour" : "\(p.minutes) minutes")." }
            ?? "It has only just started measuring, so expect the time to change. It settles after about 20 minutes on battery."
        return [first, "The time comes from how much charge your battery really lost over about the last hour, and from how you usually use this Mac.",
                "It’s an estimate, so it can be wrong. A video call, a game or a brighter screen uses more, and the time drops. macOS may show a different time, because it works it out its own way."]
    }
    /// Watts on average, for working out what an app costs you.
    func watts(_ volts: Double) -> Double? { rate.map { $0*3.6*volts } }
    /// Rounded, because nobody can know it to the minute.
    static func about(_ m: Int) -> Int { m < 20 ? m : Int((Double(m)/5).rounded())*5 }
    static func about(_ d: Date) -> Date { Date(timeIntervalSinceReferenceDate: (d.timeIntervalSinceReferenceDate/300).rounded()*300) }
}
