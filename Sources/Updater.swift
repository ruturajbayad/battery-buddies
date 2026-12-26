import AppKit
import Security

/// Keeps the app up to date from its GitHub releases: looks once a day, downloads, checks who signed it, swaps itself and reopens.
/// Only a newer version, of this same app, signed by the same developer, is ever installed.
final class Updater: ObservableObject {
    static let shared = Updater()
    static let feed = URL(string: "https://api.github.com/repos/ruturajbayad/battery-buddies/releases/latest")!
    @Published var automatic: Bool { didSet { UserDefaults.standard.set(!automatic, forKey: "noAutoUpdate") } }
    @Published private(set) var status = ""
    @Published private(set) var busy = false
    /// The panel is open: wait, so it does not vanish while you use it.
    var occupied: () -> Bool = { false }
    private var timer: Timer?, ready: URL?

    static var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0" }
    private init() { automatic = !UserDefaults.standard.bool(forKey: "noAutoUpdate") }

    /// Looks soon after opening, then every hour whether a day has passed.
    func start() {
        guard Self.canUpdate == nil else { return }
        let tick = { [weak self] in
            guard let self, self.automatic else { return }
            if self.ready != nil { self.install(); return }
            if Date().timeIntervalSince1970 - UserDefaults.standard.double(forKey: "lastUpdateCheck") > 86_000 { self.check() }
        }
        let t = Timer(timeInterval: 3600, repeats: true) { _ in tick() }
        t.tolerance = 600; RunLoop.main.add(t, forMode: .common); timer = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 20, execute: tick)
    }

    // MARK: rules, kept apart so they can be tested
    /// "2.10" is newer than "2.9". Anything that is not plain numbers is never newer.
    static func newer(_ a: String, than b: String) -> Bool {
        let n = { (s: String) -> [Int]? in let p = s.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }; return p.contains { $0 == nil || $0! < 0 } ? nil : p.map { $0! } }
        guard let x = n(a), let y = n(b) else { return false }
        for i in 0..<max(x.count, y.count) { let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0; if l != r { return l > r } }
        return false
    }
    static func parse(_ json: Data) -> (version: String, dmg: URL)? {
        guard let o = (try? JSONSerialization.jsonObject(with: json)) as? [String: Any], let tag = o["tag_name"] as? String, let files = o["assets"] as? [[String: Any]] else { return nil }
        // "update.dmg" is the same file under another name, so automatic updates don't count as new downloads on the website
        for f in files.sorted(by: { a, _ in a["name"] as? String == "update.dmg" }) { if let n = f["name"] as? String, n.hasSuffix(".dmg"), let s = f["browser_download_url"] as? String, let u = URL(string: s), trusted(u) { return (tag.hasPrefix("v") ? String(tag.dropFirst()) : tag, u) } }
        return nil
    }
    static func trusted(_ u: URL) -> Bool { u.scheme == "https" && u.host == "github.com" || u.scheme == "http" && u.host == "127.0.0.1" && testFeed != nil }
    /// `--feed http://127.0.0.1:…` tries an update from this Mac. The signature is checked all the same.
    static let testFeed: URL? = {
        let a = CommandLine.arguments
        guard let i = a.firstIndex(of: "--feed"), i + 1 < a.count, let u = URL(string: a[i+1]), u.scheme == "http", u.host == "127.0.0.1" else { return nil }
        return u
    }()
    /// The developer team that signed this copy. Nil for copies built at home, which never update themselves.
    static let team: String? = {
        var me: SecCode?, still: SecStaticCode?, info: CFDictionary?
        guard SecCodeCopySelf([], &me) == errSecSuccess, let me, SecCodeCopyStaticCode(me, [], &still) == errSecSuccess, let still,
              SecCodeCopySigningInformation(still, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let t = (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String, signed(Bundle.main.bundleURL, team: t) else { return nil }
        return t
    }()
    /// Whole and unchanged, this same app, and made with this team's Developer ID certificate from Apple.
    static func signed(_ app: URL, team: String) -> Bool {
        guard let id = Bundle.main.bundleIdentifier, team.allSatisfy({ $0.isLetter || $0.isNumber }) else { return false }
        let rule = "identifier \"\(id)\" and anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] and certificate leaf[field.1.2.840.113635.100.6.1.13] and certificate leaf[subject.OU] = \"\(team)\""
        var code: SecStaticCode?, need: SecRequirement?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code, SecRequirementCreateWithString(rule as CFString, [], &need) == errSecSuccess else { return false }
        return SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures | kSecCSCheckNestedCode), need) == errSecSuccess
    }
    /// Why this copy can't update itself, in words for the person using it. Nil when it can.
    static let canUpdate: String? = {
        let p = Bundle.main.bundleURL
        if team == nil { return "This copy was built on this Mac, so it doesn’t update itself." }
        if p.path.contains("/AppTranslocation/") || p.path.hasPrefix("/Volumes/") { return "Move Battery Buddies to Applications to get updates." }
        if !FileManager.default.isWritableFile(atPath: p.deletingLastPathComponent().path) { return "Updates need a copy in a folder you can change." }
        return nil
    }()

    // MARK: doing it
    func check(byHand: Bool = false) {
        guard !busy, let team = Self.team, Self.canUpdate == nil else { return }
        busy = true; status = "Looking for updates…"
        var r = URLRequest(url: Self.testFeed ?? Self.feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        r.setValue("BatteryBuddies", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: r) { d, resp, _ in
            guard let d, (resp as? HTTPURLResponse)?.statusCode == 200, let new = Self.parse(d) else { return self.end("Couldn’t look for updates. It will try again later.") }
            DispatchQueue.main.async { UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "lastUpdateCheck") }
            guard Self.newer(new.version, than: Self.version) else { return self.end("You have the newest version.") }
            self.say("Getting version \(new.version)…")
            URLSession.shared.downloadTask(with: new.dmg) { file, resp, _ in
                guard let file, (resp as? HTTPURLResponse)?.statusCode == 200 else { return self.end("The download didn’t finish. It will try again later.") }
                guard let app = Self.unpack(file, team: team, version: new.version) else { return self.end("The download didn’t pass its safety check, so it was not installed.") }
                DispatchQueue.main.async { self.ready = app; self.busy = false; self.status = "Version \(new.version) is ready."; self.install(now: byHand) }
            }.resume()
        }.resume()
    }
    private func say(_ s: String) { DispatchQueue.main.async { self.status = s } }
    private func end(_ s: String) { DispatchQueue.main.async { self.status = s; self.busy = false } }

    /// Takes the app out of the disk image, onto the same disk as this one, and checks the copy that will really be used.
    private static func unpack(_ dmg: URL, team: String, version: String) -> URL? {
        let fm = FileManager.default, mount = fm.temporaryDirectory.appendingPathComponent("bb-\(UUID().uuidString)")
        guard (try? fm.createDirectory(at: mount, withIntermediateDirectories: true)) != nil, tool("/usr/bin/hdiutil", ["attach", dmg.path, "-readonly", "-nobrowse", "-noautoopen", "-quiet", "-mountpoint", mount.path]) else { return nil }
        defer { _ = tool("/usr/bin/hdiutil", ["detach", mount.path, "-force", "-quiet"]); try? fm.removeItem(at: mount) }
        guard let dir = try? fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: Bundle.main.bundleURL, create: true) else { return nil }
        let copy = dir.appendingPathComponent("Battery Buddies.app")
        guard tool("/usr/bin/ditto", [mount.appendingPathComponent("Battery Buddies.app").path, copy.path]), signed(copy, team: team),
              let v = NSDictionary(contentsOf: copy.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String, v == version, newer(v, than: Self.version) else { try? fm.removeItem(at: dir); return nil }
        return copy
    }
    private static func tool(_ path: String, _ args: [String]) -> Bool {
        let p = Process(); p.executableURL = URL(fileURLWithPath: path); p.arguments = args; p.standardInput = FileHandle.nullDevice; p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return false }
        p.waitUntilExit(); return p.terminationStatus == 0
    }
    /// Swaps the app and reopens it. Waits while the panel is open, or while the lid switch is keeping a shut Mac awake.
    func install(now: Bool = false) {
        guard let app = ready, let team = Self.team else { return }
        if LidAwake.shared.on && LidAwake.flag("AppleClamshellState") || !now && occupied() { return }
        ready = nil
        let here = Bundle.main.bundleURL
        guard Self.signed(app, team: team), (try? FileManager.default.replaceItemAt(here, withItemAt: app)) != nil else { status = "Couldn’t replace the app. It will try again later."; return }
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh")
        // wait for this copy to finish, then open the new one
        let args = Self.testFeed.map { ["--feed", $0.absoluteString] } ?? (LidAwake.shared.on ? ["--keep-lid"] : [])
        p.arguments = ["-c", "pid=$1; app=$2; shift 2; while /bin/kill -0 \"$pid\" 2>/dev/null; do /bin/sleep 0.2; done; if [ $# -gt 0 ]; then exec /usr/bin/open \"$app\" --args \"$@\"; else exec /usr/bin/open \"$app\"; fi", "sh", "\(getpid())", here.path] + args
        guard (try? p.run()) != nil else { return }
        NSApp.terminate(nil)
    }
}
