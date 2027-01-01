import AppKit

/// How much the icon moves. A still picture costs nothing, so every frame not drawn is battery saved.
enum Pace: String, CaseIterable {
    case smooth = "Smooth", balanced = "Balanced", lowest = "Lowest"
    var note: String {
        switch self {
        case .smooth: return "Always at full speed. Uses the most battery."
        case .balanced: return "Full speed on the charger, half on battery. On battery it stops when you’re away."
        case .lowest: return "Still, like a normal icon. Moves when your pointer is near the menu bar."
        }
    }
    /// Seconds without touching the Mac that count as being away.
    var patience: Double { self == .smooth ? 300 : 60 }
    /// Frames a second. 0 is a still picture. `lively`: the pointer is near the menu bar, or something just changed.
    func rate(plugged: Bool, saving: Bool, pauseWhenSaving: Bool, away: Bool, lively: Bool) -> Double {
        if self == .lowest || (saving && pauseWhenSaving) { return lively ? 30 : 0 }
        // on the charger it never stops: you may just be watching it fill up
        if away { return plugged ? 30 : self == .smooth ? 10 : lively ? 30 : 0 }
        return saving || (self == .balanced && !plugged) ? 30 : 60
    }
}

/// Energy and CPU this app has used so far, from macOS's own counters.
struct Usage {
    var joules = 0.0, cpu = 0.0, wakes = 0.0, time = ProcessInfo.processInfo.systemUptime
    static func now() -> Usage {
        var i = rusage_info_v6(), u = Usage()
        let ok = withUnsafeMutablePointer(to: &i) { p in p.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(getpid(), RUSAGE_INFO_V6, $0) } }
        guard ok == 0 else { return u }
        u.joules = Double(i.ri_energy_nj)/1e9; u.wakes = Double(i.ri_pkg_idle_wkups + i.ri_interrupt_wkups)
        var r = rusage(); getrusage(RUSAGE_SELF, &r)
        u.cpu = Double(r.ru_utime.tv_sec + r.ru_stime.tv_sec) + Double(r.ru_utime.tv_usec + r.ru_stime.tv_usec)/1e6
        return u
    }
}
