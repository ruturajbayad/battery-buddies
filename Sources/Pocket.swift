import AppKit
import QuickLookThumbnailing

/// One number that moves like it is on a spring.
final class Spring {
    var v: CGFloat, t: CGFloat, s: CGFloat = 0; let k: CGFloat, d: CGFloat
    init(_ v: CGFloat, _ k: CGFloat = 260, _ d: CGFloat = 25) { self.v = v; t = v; self.k = k; self.d = d }
    func run(_ dt: CGFloat) { s += ((t - v)*k - s*d)*dt; v += s*dt }
    func jump() { v = t; s = 0 }
    /// `fine`: how close counts as arrived.
    func resting(_ fine: CGFloat) -> Bool { if abs(t - v) < fine && abs(s) < fine*8 { v = t; s = 0; return true }; return false }
}

/// A file held by the notch, drawn as a small sheet of paper. The file itself stays where it is.
final class Sheet {
    static let size = CGSize(width: 136, height: 168)
    let url: URL, layer = CALayer()
    /// True for a copy the app made itself, because the original was only temporary (a screenshot preview, a photo from an app).
    let mine: Bool
    let x = Spring(0, 230, 24), y = Spring(0, 230, 24), q = Spring(0, 200, 18), k = Spring(0.44, 260, 24)
    private var picture: CGImage?
    init(_ url: URL, mine: Bool) {
        self.url = url; self.mine = mine
        layer.bounds = CGRect(origin: .zero, size: Sheet.size); layer.contentsScale = 2; layer.anchorPoint = CGPoint(x: 0.5, y: 1)
        layer.shadowOpacity = 0.28; layer.shadowRadius = 8; layer.shadowOffset = CGSize(width: 0, height: 5)
        layer.shadowPath = CGPath(roundedRect: layer.bounds, cornerWidth: 6, cornerHeight: 6, transform: nil)
        paint()
        let ask = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 116, height: 120), scale: 2, representationTypes: .thumbnail)
        QLThumbnailGenerator.shared.generateBestRepresentation(for: ask) { [weak self] r, _ in DispatchQueue.main.async { if let i = r?.cgImage { self?.picture = i; self?.paint() } } }
    }
    private func paint() {
        let s = Sheet.size
        layer.contents = Art.image(s, scale: 2) { [self] c in
            c.R(0, 0, s.width, s.height, 6, Art.paper)
            let box = CGRect(x: 10, y: 10, width: s.width - 20, height: 122)
            if let p = picture {
                let f = min(box.width/CGFloat(p.width), box.height/CGFloat(p.height)), w = CGFloat(p.width)*f, h = CGFloat(p.height)*f
                c.picture(p, CGRect(x: box.midX - w/2, y: box.midY - h/2, width: w, height: h))
            } else {
                var r = CGRect(x: box.midX - 42, y: box.midY - 42, width: 84, height: 84)
                if let i = NSWorkspace.shared.icon(forFile: url.path).cgImage(forProposedRect: &r, context: nil, hints: nil) { c.picture(i, CGRect(x: box.midX - 42, y: box.midY - 42, width: 84, height: 84)) }
            }
            c.T(Art.fit(url.lastPathComponent, s.width - 22, 16, .medium), 11, 154, 16, .medium, Art.pen)
        }
    }
    func contains(_ p: CGPoint) -> Bool { let w = Sheet.size.width*k.v/2 + 2, h = Sheet.size.height*k.v; return abs(p.x - x.v) < w && p.y < y.v + 3 && p.y > y.v - h }
    func place() {
        layer.position = CGPoint(x: x.v, y: y.v)
        layer.setAffineTransform(CGAffineTransform(rotationAngle: q.v * .pi/180).scaledBy(x: k.v, y: k.v))
    }
}

/// The list of held files. Remembered when the app restarts.
final class Pocket {
    static let most = 8
    static let folder: URL = {
        let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Battery Buddies/Pocket")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true); return u
    }()
    private(set) var sheets: [Sheet] = []
    private let d: UserDefaults
    init(_ d: UserDefaults) {
        self.d = d
        for b in d.array(forKey: "notchFiles") as? [Data] ?? [] {
            var old = false
            if let u = try? URL(resolvingBookmarkData: b, options: [.withoutUI, .withoutMounting], bookmarkDataIsStale: &old), FileManager.default.fileExists(atPath: u.path) { sheets.append(Sheet(u, mine: Pocket.isMine(u))) }
        }
    }
    private func save() { d.set(sheets.compactMap { try? $0.url.bookmarkData() }, forKey: "notchFiles") }
    static func isMine(_ u: URL) -> Bool { u.standardizedFileURL.path.hasPrefix(folder.standardizedFileURL.path + "/") }
    /// Files in temporary folders are about to vanish, so those are copied. Everything else is only remembered.
    static func isTemporary(_ u: URL) -> Bool { let p = u.resolvingSymlinksInPath().path; return p.hasPrefix("/var/folders/") || p.hasPrefix("/private/var/folders/") || p.hasPrefix("/tmp/") || p.hasPrefix("/private/tmp/") }
    @discardableResult func add(_ u: URL) -> Sheet? {
        guard sheets.count < Pocket.most, FileManager.default.fileExists(atPath: u.path), !sheets.contains(where: { $0.url.standardizedFileURL == u.standardizedFileURL }) else { return nil }
        var file = u
        if !Pocket.isMine(u), Pocket.isTemporary(u) {
            let spot = Pocket.folder.appendingPathComponent(UUID().uuidString)
            file = spot.appendingPathComponent(u.lastPathComponent)
            do { try FileManager.default.createDirectory(at: spot, withIntermediateDirectories: true); try FileManager.default.copyItem(at: u, to: file) } catch { return nil }
        }
        let s = Sheet(file, mine: Pocket.isMine(file)); sheets.append(s); save(); return s
    }
    /// Lets go of a file. The original is never touched; a copy made by the app goes to the Trash.
    func remove(_ s: Sheet) {
        sheets.removeAll { $0 === s }; s.layer.removeFromSuperlayer(); save()
        // whoever received it may still be reading it
        if s.mine { DispatchQueue.main.asyncAfter(deadline: .now() + 60) { try? FileManager.default.trashItem(at: s.url, resultingItemURL: nil); rmdir(s.url.deletingLastPathComponent().path) } }
    }
}
