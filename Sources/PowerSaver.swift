import AppKit

/// The Mac's own Low Power Mode. Reading it is free; changing it needs an administrator, so macOS shows its own password box the first time.
final class PowerSaver: ObservableObject {
    static let shared = PowerSaver()
    @Published private(set) var on = ProcessInfo.processInfo.isLowPowerModeEnabled
    @Published private(set) var busy = false
    @Published private(set) var asking = false
    @Published private(set) var installed = PowerSaver.ruleInstalled
    @Published private(set) var current = PowerSaver.ruleCurrent
    @Published private(set) var error: String?
    private var watch: NSObjectProtocol?

    private init() {
        // also follows changes made in System Settings or by macOS itself
        watch = NotificationCenter.default.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in self?.read() }
    }
    private func read() { let v = ProcessInfo.processInfo.isLowPowerModeEnabled; if v != on { on = v } }

    /// Battery and charger have separate settings. Only the one in use is changed.
    static func command(on: Bool, plugged: Bool) -> String { "/usr/bin/pmset \(plugged ? "-c" : "-b") lowpowermode \(on ? 1 : 0)" }
    // MARK: One-time setup
    // A rule in sudoers.d lets this user run exactly these commands (four for Low Power Mode, two for the lid) without a password, and nothing else.
    static let rulePath = "/etc/sudoers.d/batterybuddies"
    static var ruleInstalled: Bool { FileManager.default.fileExists(atPath: rulePath) }
    /// The rule can't be read back, but its size shows whether it is this version or an older one without the lid commands.
    static var ruleCurrent: Bool { (try? FileManager.default.attributesOfItem(atPath: rulePath)[.size] as? Int) == rule().utf8.count + 1 }
    static func rule(uid: uid_t = getuid()) -> String {
        let all = [false, true].flatMap { p in [false, true].map { command(on: $0, plugged: p) } } + [false, true].map(LidAwake.command)
        return "#\(uid) ALL=(root) NOPASSWD: " + all.joined(separator: ", ")
    }
    /// Checks the rule before putting it in place, so a mistake can never break sudo. Then makes the change.
    static func setupCommand(on: Bool, plugged: Bool) -> String { setupCommand(then: command(on: on, plugged: plugged)) }
    static func setupCommand(then change: String) -> String {
        "t=$(/usr/bin/mktemp /private/var/root/bb.XXXXXX) && /usr/bin/printf '%s\\n' '\(rule())' > $t && /usr/sbin/visudo -cqf $t && /usr/bin/install -m 0440 -o root -g wheel $t \(rulePath); /bin/rm -f $t; \(change)"
    }
    static func asAdmin(_ shell: String, prompt: String) -> String {
        let q = { (s: String) in s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") }
        return "do shell script \"\(q(shell))\" with prompt \"\(q(prompt))\" with administrator privileges"
    }
    static func setupScript(on: Bool, plugged: Bool) -> String {
        asAdmin(setupCommand(on: on, plugged: plugged), prompt: "Battery Buddies wants to turn Low Power Mode \(on ? "on" : "off"), and to switch it without asking again. You only need to do this once.")
    }
    static let removeScript = asAdmin("/bin/rm -f \(rulePath)", prompt: "Battery Buddies will ask for your password again each time it switches Low Power Mode.")

    static func run(_ tool: String, _ args: [String], then: @escaping (Int32, String) -> Void) {
        let p = Process(), err = Pipe()
        p.executableURL = URL(fileURLWithPath: tool); p.arguments = args
        p.standardError = err; p.standardOutput = FileHandle.nullDevice; p.standardInput = FileHandle.nullDevice
        p.terminationHandler = { p in
            let said = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            // give macOS a moment to report the new state
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { then(p.terminationStatus, said) }
        }
        do { try p.run() } catch { then(1, error.localizedDescription) }
    }

    private func run(_ tool: String, _ args: [String], then: @escaping (Int32, String) -> Void) { PowerSaver.run(tool, args, then: then) }
    func checkRule() { installed = PowerSaver.ruleInstalled; current = PowerSaver.ruleCurrent }

    func set(_ want: Bool) {
        guard !busy, want != on else { return }
        busy = true; asking = false; error = nil
        let plugged = BatteryState.read().plugged
        let ask = { [self] in
            asking = true
            run("/usr/bin/osascript", ["-e", PowerSaver.setupScript(on: want, plugged: plugged)]) { [self] in finished(want: want, status: $0, said: $1) }
        }
        guard PowerSaver.ruleInstalled else { ask(); return }
        // -n: never ask. If the rule doesn't work any more, fall back to the password box, which repairs it.
        run("/usr/bin/sudo", ["-n"] + PowerSaver.command(on: want, plugged: plugged).split(separator: " ").map(String.init)) { [self] status, said in
            if status == 0 { finished(want: want, status: 0, said: said) } else { ask() }
        }
    }
    /// Takes the rule away again.
    func forget() {
        guard !busy, !LidAwake.shared.on else { return } // turning the lid setting off again needs the rule
        busy = true; asking = true; error = nil
        run("/usr/bin/osascript", ["-e", PowerSaver.removeScript]) { [self] status, said in
            busy = false; asking = false; checkRule()
            if status != 0, !said.contains("-128") { error = "Couldn’t remove the permission. An administrator password is needed." }
        }
    }
    func finished(want: Bool, status: Int32, said: String) {
        busy = false; asking = false; checkRule(); read()
        if status == 0 { error = on == want ? nil : "macOS didn’t change Low Power Mode. Try System Settings → Battery." }
        else if said.contains("-128") { error = nil } // cancelled: the switch simply stays as it was
        else { error = "Couldn’t change Low Power Mode. An administrator password is needed." }
    }
}
