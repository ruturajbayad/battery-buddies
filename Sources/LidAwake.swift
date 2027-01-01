import AppKit
import IOKit

/// Keeps the Mac working while its lid is closed. macOS only offers one switch for this, "never sleep", and it needs an administrator.
/// A closed Mac that never sleeps can run flat or get hot in a bag, so this turns itself off: under 15% battery or when hot with the lid closed, and when the app stops.
final class LidAwake: ObservableObject {
    static let shared = LidAwake()
    @Published private(set) var on = LidAwake.flag("SleepDisabled")
    @Published private(set) var busy = false
    @Published private(set) var asking = false
    @Published private(set) var error: String?
    /// Why it last turned itself off.
    @Published private(set) var note: String?
    static let lowest = 15

    static func command(on: Bool) -> String { "/usr/bin/pmset -a disablesleep \(on ? 1 : 0)" }
    /// A yes/no value from the Mac's power controller. Free to read, no permission needed.
    static func flag(_ key: String) -> Bool {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain")); guard root != 0 else { return false }
        defer { IOObjectRelease(root) }
        return IORegistryEntryCreateCFProperty(root, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool ?? false
    }
    /// The reason to stop, if there is one.
    static func reasonToStop(_ b: BatteryState, _ heat: ProcessInfo.ThermalState) -> String? {
        if heat == .serious || heat == .critical { return "Turned off because your Mac got hot." }
        if b.present, !b.plugged, b.level < lowest { return "Turned off: battery went under \(lowest)%." }
        return nil
    }

    // MARK: Safety net
    /// A tiny helper waits on a pipe that only this app holds. If the app quits or crashes the pipe closes, and the helper lets the Mac sleep again.
    static func guardian(then command: String) -> (Process, Pipe)? {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = ["-c", "read -r x; \(command)"]
        p.standardInput = pipe; p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return nil }
        try? pipe.fileHandleForReading.close()
        return (p, pipe)
    }
    /// Allows sleep again. If the lid is shut and nothing is plugged in, sleeps right away.
    static let letSleep = "/usr/bin/sudo -n \(command(on: false)); /usr/sbin/ioreg -r -k AppleClamshellState -d 1 | /usr/bin/grep -q '\"AppleClamshellState\" = Yes' && /usr/bin/pmset -g batt | /usr/bin/grep -q 'Battery Power' && /usr/bin/pmset sleepnow"
    private var net: (Process, Pipe)?, activity: NSObjectProtocol?, lidWasClosed = false, retryAt = 0.0
    /// True when this app turned it on, so another app's choice is never undone.
    private var mine: Bool {
        get { UserDefaults.standard.bool(forKey: "lidAwakeOn") }
        set { UserDefaults.standard.set(newValue, forKey: "lidAwakeOn") }
    }
    /// Call once at launch: tidies up if the Mac lost power while this was on.
    /// `resume`: the app was only restarted for an update, so put the switch back on once the old copy's helper has finished.
    func start(resume: Bool = false) {
        if resume { DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [self] in on = LidAwake.flag("SleepDisabled"); set(true) }; return }
        if mine { if on { stop(nil) } else { mine = false } }
    }

    func set(_ want: Bool) {
        guard !busy, want != on else { return }
        error = nil; note = nil
        if want, let r = LidAwake.reasonToStop(.read(), ProcessInfo.processInfo.thermalState) {
            error = r.contains("hot") ? "Your Mac is too hot right now. Try again when it cools down." : "Plug in first: your battery is under \(LidAwake.lowest)%."; return
        }
        change(want, mayAsk: true)
    }
    private func stop(_ why: String?) { change(false, mayAsk: false) { [self] in
        note = why
        // the lid is already shut, so macOS won't notice it closing: sleep now
        if why != nil, LidAwake.flag("AppleClamshellState") { PowerSaver.run("/usr/bin/pmset", ["sleepnow"]) { _, _ in } }
    } }
    private func change(_ want: Bool, mayAsk: Bool, then: @escaping () -> Void = {}) {
        busy = true
        let done = { [self] (status: Int32, said: String) in
            finished(want: want, status: status, said: said)
            if on == want { then() }
        }
        PowerSaver.run("/usr/bin/sudo", ["-n"] + LidAwake.command(on: want).split(separator: " ").map(String.init)) { [self] status, said in
            if status == 0 || !mayAsk { done(status, said); return }
            asking = true
            PowerSaver.run("/usr/bin/osascript", ["-e", LidAwake.setupScript(on: want)], then: done)
        }
    }
    static func setupScript(on: Bool) -> String {
        PowerSaver.asAdmin(PowerSaver.setupCommand(then: command(on: on)), prompt: "Battery Buddies wants to \(on ? "keep your Mac working with the lid closed" : "let your Mac sleep again"), and to switch this without asking again. You only need to do this once.")
    }
    func finished(want: Bool, status: Int32, said: String) {
        busy = false; asking = false; on = LidAwake.flag("SleepDisabled"); PowerSaver.shared.checkRule()
        if status == 0, on == want { error = nil; mine = on; watch(on) }
        else if said.contains("-128") { error = nil } // cancelled: nothing changed
        else { error = want ? "Couldn’t turn this on. An administrator password is needed." : "Couldn’t turn this off. Try the switch again." }
    }
    private func watch(_ yes: Bool) {
        net?.0.terminate(); net = nil
        if let a = activity { ProcessInfo.processInfo.endActivity(a); activity = nil }
        guard yes else { return }
        lidWasClosed = false; retryAt = 0
        net = LidAwake.guardian(then: LidAwake.letSleep)
        // keeps the checks below on time while no window is showing
        activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Watching battery and heat while the lid may be closed")
    }
    /// The same looks as `check`, for measuring what they cost.
    static func rehearse() { _ = flag("SleepDisabled"); _ = flag("AppleClamshellState"); _ = reasonToStop(.read(), ProcessInfo.processInfo.thermalState) }
    /// Every two seconds, or ten with the screen off. Only while on.
    func check() {
        guard mine, on, !busy else { return }
        if !LidAwake.flag("SleepDisabled") { on = false; mine = false; watch(false); return } // switched off somewhere else
        let closed = LidAwake.flag("AppleClamshellState")
        // the screen would otherwise stay lit under the lid; this also locks it if you have that set
        if closed, !lidWasClosed, NSScreen.screens.count < 2 { PowerSaver.run("/usr/bin/pmset", ["displaysleepnow"]) { _, _ in } }
        lidWasClosed = closed
        let now = ProcessInfo.processInfo.systemUptime
        if closed, now >= retryAt, let why = LidAwake.reasonToStop(.read(), ProcessInfo.processInfo.thermalState) { retryAt = now + 60; stop(why) }
    }
    /// The app is quitting: the helper does the work as soon as the pipe closes.
    func quit() { if mine, on { mine = false; try? net?.1.fileHandleForWriting.close() } }
}
