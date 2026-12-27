import AppKit
import ImageIO

/// The song playing in Spotify or Apple Music, and the three buttons for it.
/// Both apps announce every change to the whole Mac, so showing the song needs no permission. Pressing a button does: macOS asks once for each app.
final class Music {
    static let shared = Music()
    enum App: String, CaseIterable {
        case spotify = "com.spotify.client", music = "com.apple.Music"
        var name: String { self == .spotify ? "Spotify" : "Music" }
        fileprivate var news: Notification.Name { .init(self == .spotify ? "com.spotify.client.PlaybackStateChanged" : "com.apple.Music.playerInfo") }
        fileprivate var family: String { self == .spotify ? "spfy" : "hook" }
        fileprivate var running: NSRunningApplication? { NSRunningApplication.runningApplications(withBundleIdentifier: rawValue).first { !$0.isTerminated } }
    }
    enum Button: String { case back = "Prev", play = "PlPs", next = "Next" }
    enum Trouble { case refused(App) }
    struct Song: Equatable { var title: String, artist: String, playing: Bool, app: App, id = ""
        /// How long it is and how far it was, in seconds, when Spotify last said so. Apple Music doesn't say.
        var length = 0.0, reached = 0.0, at = 0.0
        func done(_ now: Double) -> Double { length > 0 ? min(1, max(0, (reached + (playing ? now - at : 0))/length)) : 0 }
        /// The same song, whether it plays or not.
        var key: String { [app.rawValue, id, title, artist].joined(separator: "\n") }
    }

    private(set) var song: Song? { didSet { guard song != oldValue else { return }; if song?.key != oldValue?.key { cover = nil; asked = ""; tries = 0 }; changed() } }
    private(set) var cover: CGImage?; private var asked = "", tries = 0
    /// For tests: an address that never answers, instead of Spotify's.
    var page: (String) -> URL? = Music.page
    var changed: () -> Void = {}, trouble: (Trouble) -> Void = { _ in }
    private var on = false
    // a player that is busy must never hold up the notch
    private let line = DispatchQueue(label: "music", qos: .userInitiated)

    func start() {
        if on { return }; on = true
        for a in App.allCases { DistributedNotificationCenter.default().addObserver(self, selector: #selector(heard(_:)), name: a.news, object: nil, suspensionBehavior: .deliverImmediately) }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(quit(_:)), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        look()
    }
    func stop() { guard on else { return }; on = false; DistributedNotificationCenter.default().removeObserver(self); NSWorkspace.shared.notificationCenter.removeObserver(self); song = nil }

    @objc private func heard(_ n: Notification) {
        guard let a = App.allCases.first(where: { $0.news == n.name }) else { return }
        let info = n.userInfo ?? [:]; DispatchQueue.main.async { self.take(info, a) }
    }
    @objc private func quit(_ n: Notification) {
        let id = (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier; DispatchQueue.main.async { if id == self.song?.app.rawValue { self.song = nil } }
    }
    func take(_ info: [AnyHashable: Any], _ a: App) { song = Music.after(song, Music.read(info, a), a) }

    /// What an announcement says. Nothing when it has stopped.
    static func read(_ i: [AnyHashable: Any], _ a: App) -> Song? {
        let state = (i["Player State"] as? String ?? "").lowercased(), text = { (k: String) in (i[k] as? String ?? "").components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(in: .whitespaces) }
        guard state == "playing" || state == "paused" else { return nil }
        let t = text("Name"); return Song(title: t.isEmpty ? a.name : t, artist: text("Artist"), playing: state == "playing", app: a, id: text("Track ID"), length: a == .spotify && i["Playback Position"] is NSNumber ? max(0, ((i["Duration"] as? NSNumber)?.doubleValue ?? 0)/1000) : 0, reached: max(0, (i["Playback Position"] as? NSNumber)?.doubleValue ?? 0), at: a == .spotify && i["Playback Position"] is NSNumber ? CACurrentMediaTime() : 0)
    }
    /// With both apps open, the one that plays wins, and one going quiet doesn't take the other's place.
    static func after(_ old: Song?, _ new: Song?, _ a: App) -> Song? {
        guard let o = old, o.app != a else { return new }
        return new?.playing == true ? new : o
    }

    func press(_ b: Button) {
        guard let a = song?.app else { return }
        line.async { [self] in
            // only ever talks to an app that is already open, so it can't start one
            guard let pid = a.running?.processIdentifier else { DispatchQueue.main.async { self.song = nil }; return }
            let to = NSAppleEventDescriptor(processIdentifier: pid)
            if allowed(to, ask: true) == OSStatus(errAEEventNotPermitted) { DispatchQueue.main.async { self.trouble(.refused(a)) }; return }
            // the button changes at once; the player's own announcement follows and has the last word
            if b == .play { DispatchQueue.main.async { self.flip() } }
            let e = NSAppleEventDescriptor(eventClass: code(a.family), eventID: code(b.rawValue), targetDescriptor: to, returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
            _ = try? e.sendEvent(options: [.waitForReply, .neverInteract], timeout: 3)
            // Apple Music may have just been allowed, so its cover can be had now
            if a == .music { DispatchQueue.main.async { if self.cover == nil { self.asked = ""; self.wantCover() } } }
        }
    }
    func flip() { guard var s = song else { return }; let t = CACurrentMediaTime(); if s.length > 0 { s.reached = s.done(t)*s.length; s.at = t }; s.playing.toggle(); song = s }
    /// The song that was already playing when Battery Buddies started. Only asks an app you have already allowed.
    private func look() {
        line.async { [self] in for a in App.allCases {
            guard let pid = a.running?.processIdentifier else { continue }
            let to = NSAppleEventDescriptor(processIdentifier: pid); guard allowed(to, ask: false) == noErr, let s = get(to, ["pPlS"])?.enumCodeValue, s == code("kPSP") || s == code("kPSp"), let t = get(to, ["pTrk", "pnam"])?.stringValue else { continue }
            let i: [AnyHashable: Any] = ["Player State": s == code("kPSP") ? "Playing" : "Paused", "Name": t, "Artist": get(to, ["pTrk", "pArt"])?.stringValue ?? "", "Track ID": a == .spotify ? get(to, ["pTrk", "ID  "])?.stringValue ?? "" : ""]
            DispatchQueue.main.async { if self.on, self.song == nil || self.song?.app != a { self.take(i, a) } }
        } }
    }
    // MARK: the cover
    /// The cover also gives the lights their colours. Paused songs load nothing until you open the notch.
    func wantCover() {
        guard let s = song, cover == nil, asked != s.key else { return }; asked = s.key
        let got = { (d: Data?) in let i = d.flatMap(Music.small); DispatchQueue.main.async {
            // a song skipped in the meantime keeps its hands off the next one; without internet it is tried again when the notch next opens
            guard self.song?.key == s.key else { return }; if let i { self.cover = i; self.changed(); return }; self.asked = ""; self.tries += 1
            // a slow answer is asked for again, three times at most, and only while the song is on
            guard s.app == .spotify, self.tries < 4 else { return }; DispatchQueue.main.asyncAfter(deadline: .now() + Double(self.tries*2 - 1)) { if self.song?.key == s.key, self.song?.playing == true { self.wantCover() } }
        } }
        if s.app == .spotify {
            guard let u = page(s.id) else { return }
            let net = Music.net(); net.dataTask(with: u) { d, _, _ in guard let p = d.flatMap(Music.picture) else { got(nil); net.finishTasksAndInvalidate(); return }; net.dataTask(with: p) { d, _, _ in got(d) }.resume(); net.finishTasksAndInvalidate() }.resume()
        } else {
            line.async { [self] in
                guard let pid = s.app.running?.processIdentifier else { return }; let to = NSAppleEventDescriptor(processIdentifier: pid)
                if allowed(to, ask: false) == noErr { got(get(to, ["pTrk", "cArt", "pRaw"])?.data) }
            }
        }
    }
    /// Keeps nothing on disk and sends no cookies. New for every cover: Spotify often never answers on a connection that was used before.
    private static func net() -> URLSession { let c = URLSessionConfiguration.ephemeral; c.timeoutIntervalForRequest = 4; c.timeoutIntervalForResource = 10; c.httpShouldSetCookies = false; c.httpCookieAcceptPolicy = .never; c.waitsForConnectivity = false; return URLSession(configuration: c) }
    /// Spotify's public page about a song. Your own files and adverts have none.
    static func page(_ id: String) -> URL? {
        let p = id.split(separator: ":"); guard p.count == 3, p[0] == "spotify", p[1] == "track" || p[1] == "episode", p[2].allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
        return URL(string: "https://open.spotify.com/oembed?url=\(id)")
    }
    /// The picture's address, only if it is on Spotify's own servers.
    static func picture(_ d: Data) -> URL? {
        guard let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let s = j["thumbnail_url"] as? String, let u = URL(string: s), u.scheme == "https", u.user == nil, let h = u.host?.lowercased(), h.hasSuffix(".spotifycdn.com") || h.hasSuffix(".scdn.co") else { return nil }
        return u
    }
    /// A small copy, so a huge cover never stays in memory.
    static func small(_ d: Data) -> CGImage? {
        guard d.count > 0, d.count < 30_000_000, let s = CGImageSourceCreateWithData(d as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 160, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
    }

    private func allowed(_ to: NSAppleEventDescriptor, ask: Bool) -> OSStatus { AEDeterminePermissionToAutomateTarget(to.aeDesc, typeWildCard, typeWildCard, ask) }
    private func get(_ to: NSAppleEventDescriptor, _ path: [String]) -> NSAppleEventDescriptor? {
        var from = NSAppleEventDescriptor.null()
        for p in path {
            let o = NSAppleEventDescriptor.record(); let first = p == "cArt" // the first of a list, not a property
            o.setDescriptor(.init(typeCode: code(first ? p : "prop")), forKeyword: code("want")); o.setDescriptor(.init(enumCode: code(first ? "indx" : "prop")), forKeyword: code("form"))
            o.setDescriptor(first ? .init(int32: 1) : .init(typeCode: code(p)), forKeyword: code("seld")); o.setDescriptor(from, forKeyword: code("from")); guard let c = o.coerce(toDescriptorType: code("obj ")) else { return nil }; from = c
        }
        let e = NSAppleEventDescriptor(eventClass: code("core"), eventID: code("getd"), targetDescriptor: to, returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID)); e.setParam(from, forKeyword: code("----"))
        return (try? e.sendEvent(options: [.waitForReply, .neverInteract], timeout: 2))?.paramDescriptor(forKeyword: code("----"))
    }
    private func code(_ s: String) -> FourCharCode { s.utf8.reduce(0) { $0 << 8 | FourCharCode($1) } }
}
