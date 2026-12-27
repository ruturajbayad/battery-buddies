import AppKit
import Combine
import Security
import Sparkle

/// Updates come through Sparkle. It reads appcast.xml from the GitHub repository, and only installs what was signed with our own
/// private key and our Developer ID. New versions install by themselves at a quiet moment, or straight away from "Check for Updates…".
final class Updater: NSObject, ObservableObject, SPUUpdaterDelegate {
    static let shared = Updater()
    @Published var automatic = true { didSet { if automatic != oldValue, started { apply() } } }
    @Published private(set) var canCheck = false
    @Published private(set) var last: Date?
    /// Something is open or running that an update must not interrupt.
    var occupied: () -> Bool = { false }
    private var bag = Set<AnyCancellable>(), started = false, ready: (() -> Void)?, timer: Timer?
    private lazy var controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
    private let d = UserDefaults.standard

    static var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0" }
    static var key: String { Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String ?? "" }
    /// Why this copy can't update itself, in words for the person using it. Nil when it can.
    static let canUpdate: String? = {
        let p = Bundle.main.bundleURL
        if team == nil || key.isEmpty { return "This copy was built on this Mac, so it doesn’t update itself." }
        if p.path.contains("/AppTranslocation/") || p.path.hasPrefix("/Volumes/") { return "Move Battery Buddies to Applications to get updates." }
        return nil
    }()
    /// The developer team that signed this copy.
    static let team: String? = {
        var me: SecCode?, still: SecStaticCode?, info: CFDictionary?
        guard SecCodeCopySelf([], &me) == errSecSuccess, let me, SecCodeCopyStaticCode(me, [], &still) == errSecSuccess, let still,
              SecCodeCopySigningInformation(still, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess else { return nil }
        return (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
    }()

    func start() {
        guard !started, Updater.canUpdate == nil else { return }
        let u = controller.updater
        do { try u.start() } catch { NSLog("Updates are off: \(error.localizedDescription)"); return }
        // someone who switched updates off in an older version keeps them off
        if d.bool(forKey: "noAutoUpdate") { u.automaticallyChecksForUpdates = false; u.automaticallyDownloadsUpdates = false }; d.removeObject(forKey: "noAutoUpdate")
        automatic = u.automaticallyChecksForUpdates && u.automaticallyDownloadsUpdates; started = true
        u.publisher(for: \.canCheckForUpdates).receive(on: DispatchQueue.main).sink { [weak self] in self?.canCheck = $0 }.store(in: &bag)
        u.publisher(for: \.lastUpdateCheckDate).receive(on: DispatchQueue.main).sink { [weak self] in self?.last = $0 }.store(in: &bag)
        if Updater.testFeed != nil { u.checkForUpdatesInBackground() }
    }
    private func apply() { let u = controller.updater; u.automaticallyChecksForUpdates = automatic; u.automaticallyDownloadsUpdates = automatic }
    /// Shows Sparkle's window. The app has no Dock icon, so it has to come to the front first.
    func check() { guard started else { return }; NSApp.activate(ignoringOtherApps: true); controller.checkForUpdates(nil) }
    var status: String {
        guard let l = last else { return "" }; let f = RelativeDateTimeFormatter(); f.unitsStyle = .full
        return Date().timeIntervalSince(l) < 90 ? "Checked just now." : "Checked \(f.localizedString(for: l, relativeTo: Date()))."
    }

    // MARK: choosing the moment
    private var mustWait: Bool { occupied() || LidAwake.shared.on && LidAwake.flag("AppleClamshellState") }
    /// This app is never quit, so "install when it quits" would never come. Install as soon as nothing is in the way.
    func updater(_ u: SPUUpdater, willInstallUpdateOnQuit i: SUAppcastItem, immediateInstallationBlock go: @escaping () -> Void) -> Bool { whenFree(go); return true }
    func updater(_ u: SPUUpdater, shouldPostponeRelaunchForUpdate i: SUAppcastItem, untilInvokingBlock go: @escaping () -> Void) -> Bool {
        guard Cleaner.shared.on || LidAwake.shared.on && LidAwake.flag("AppleClamshellState") else { return false }; whenFree(go); return true
    }
    private func whenFree(_ go: @escaping () -> Void) {
        ready = go; timer?.invalidate()
        let t = Timer(timeInterval: Updater.testFeed == nil ? 20 : 1, repeats: true) { [weak self] t in guard let self, let go = self.ready else { t.invalidate(); return }; if self.mustWait { return }; t.invalidate(); self.ready = nil; go() }
        t.tolerance = 2; RunLoop.main.add(t, forMode: .common); timer = t
    }
    func updaterWillRelaunchApplication(_ u: SPUUpdater) { if LidAwake.shared.on { d.set(Date(), forKey: "keepLidAfterUpdate") } }
    /// True once, just after an update, when the lid switch was on before it.
    static func keepsLid(_ d: UserDefaults, now: Date = Date()) -> Bool {
        defer { d.removeObject(forKey: "keepLidAfterUpdate") }; guard let t = d.object(forKey: "keepLidAfterUpdate") as? Date else { return false }; let s = now.timeIntervalSince(t); return s >= 0 && s < 300
    }

    // MARK: trying it on this Mac
    /// A practice copy (see updatetest.sh) reads its feed from this Mac. The signatures are checked all the same.
    static let testFeed: String? = {
        guard Bundle.main.bundleIdentifier == "local.batterybuddies.uptest", let p = Bundle.main.object(forInfoDictionaryKey: "BBTestPort") as? String, let n = Int(p) else { return nil }
        return "http://127.0.0.1:\(n)/appcast.xml"
    }()
    func feedURLString(for u: SPUUpdater) -> String? { Updater.testFeed }
    func updater(_ u: SPUUpdater, didAbortWithError e: Error) { if Updater.testFeed != nil { Updater.tell("stopped: \((e as NSError).code) \(e.localizedDescription)") } }
    static func tell(_ s: String) { let f = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("log.txt"); if let h = try? FileHandle(forWritingTo: f) { h.seekToEndOfFile(); h.write(Data("\(version): \(s)\n".utf8)); try? h.close() } }
}
