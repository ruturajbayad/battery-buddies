import AppKit
import IOKit

/// Finds the app that uses the most battery, from the energy counters macOS keeps for every program. Nothing leaves the Mac.
final class Energy {
    static let shared = Energy()
    struct Hog: Equatable {
        var pid: pid_t, name: String, watts: Double, minutes: Int
        /// "Chrome" instead of "Google Chrome", so there is room for the minutes you get back.
        var short: String { for p in ["Google ", "Microsoft ", "Adobe ", "Visual Studio "] where name.hasPrefix(p) && name.count > p.count + 2 { return p == "Visual Studio " ? "VS " + name.dropFirst(p.count) : String(name.dropFirst(p.count)) }; return name }
    }
    private typealias Owner = @convention(c) (pid_t) -> pid_t
    /// Which app a helper program belongs to (a browser runs dozens). Without it, helpers simply count for themselves.
    private static let owner = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid").map { unsafeBitCast($0, to: Owner.self) }
    private var past: [(time: Double, used: [pid_t: UInt64])] = []

    private static func read() -> [pid_t: UInt64] {
        var ids = [pid_t](repeating: 0, count: 6000), out: [pid_t: UInt64] = [:]
        let n = Int(proc_listallpids(&ids, Int32(ids.count * MemoryLayout<pid_t>.size)))
        for id in ids.prefix(max(0, n)) where id > 0 {
            var r = rusage_info_v6()
            if withUnsafeMutablePointer(to: &r, { $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(id, RUSAGE_INFO_V6, $0) } }) == 0 { out[id] = r.ri_energy_nj }
        }
        return out
    }
    /// About 3 ms. Called once a minute on battery and when the notch opens.
    func sample() {
        let now = ProcessInfo.processInfo.systemUptime
        if let l = past.last, now - l.time < 5 { return }
        past.append((now, Energy.read())); past.removeAll { now - $0.time > 400 }
    }
    func forget() { past = [] }
    /// Seconds of history behind the answer.
    var span: Double { past.count < 2 ? 0 : past.last!.time - past[0].time }

    /// Watts per app over the last few minutes, biggest first.
    func apps() -> [(pid: pid_t, watts: Double)] {
        guard span >= 4, let a = past.first, let b = past.last else { return [] }
        var sum: [pid_t: Double] = [:]
        for (p, v) in b.used { if let u = a.used[p], v > u { sum[Energy.owner.map { $0(p) } ?? p, default: 0] += Double(v - u)/1e9/(b.time - a.time) } }
        return sum.map { ($0.key, $0.value) }.sorted { $0.1 > $1.1 }
    }
    /// The biggest user you could quit, if quitting it gives at least ten more minutes.
    func hog(_ b: BatteryState) -> Hog? {
        guard !b.plugged, let left = b.minutes, let total = Energy.drain() else { return nil }
        for (pid, w) in apps().prefix(8) {
            guard let r = NSRunningApplication(processIdentifier: pid), r.activationPolicy == .regular, pid != getpid(), r.bundleIdentifier != "com.apple.finder", let name = r.localizedName else { continue }
            let m = Energy.gain(left: left, app: w, total: total)
            return m >= 10 ? Hog(pid: pid, name: name, watts: w, minutes: m) : nil
        }
        return nil
    }
    /// Extra minutes without that app. Never promises more than double.
    static func gain(left: Int, app: Double, total: Double) -> Int {
        guard total > 0.5, app > 0 else { return 0 }
        let share = min(0.5, app/total); return Int(Double(left)*share/(1 - share))
    }
    /// Watts leaving the battery right now.
    static func drain() -> Double? {
        let s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery")); guard s != 0 else { return nil }
        defer { IOObjectRelease(s) }
        let v = { (k: String) in (IORegistryEntryCreateCFProperty(s, k as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? NSNumber)?.int64Value }
        guard let a = v("Amperage"), let u = v("Voltage"), a < 0 else { return nil }
        // the average is steadier than this very moment
        return Forecast.shared.watts(Double(u)/1000) ?? Double(-a)*Double(u)/1e6
    }
}

/// Keeps the screen on while you read or present. No password needed, unlike the lid switch.
final class StayAwake {
    static let shared = StayAwake()
    private var hold: NSObjectProtocol?
    var on: Bool { hold != nil }
    func set(_ want: Bool) {
        if want == on { return }
        if want { hold = ProcessInfo.processInfo.beginActivity(options: [.idleDisplaySleepDisabled, .idleSystemSleepDisabled], reason: "Keep screen on is switched on in the notch") }
        else if let h = hold { ProcessInfo.processInfo.endActivity(h); hold = nil }
    }
}
