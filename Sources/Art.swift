import AppKit
import CoreText

/// Colours and small drawing helpers for the notch. All drawing is top-down, in the design's own units.
enum Art {
    static func rgb(_ h: Int, _ a: CGFloat = 1) -> CGColor { CGColor(srgbRed: CGFloat(h >> 16 & 255)/255, green: CGFloat(h >> 8 & 255)/255, blue: CGFloat(h & 255)/255, alpha: a) }
    static let ink = rgb(0x000000), warm = rgb(0xf1eee8), dim = rgb(0x97938e), rail = rgb(0x3b393d), amber = rgb(0xe9a23b), key = rgb(0x29282b), keyOver = rgb(0x38373b), paper = rgb(0xfdfcfa), pen = rgb(0x2f2c31), clear = rgb(0, 0)
    static func image(_ s: CGSize, scale: CGFloat, _ f: (CGContext) -> Void) -> CGImage? {
        guard let c = CGContext(data: nil, width: Int((s.width*scale).rounded(.up)), height: Int((s.height*scale).rounded(.up)), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        c.translateBy(x: 0, y: CGFloat(c.height)); c.scaleBy(x: scale, y: -scale); f(c); return c.makeImage()
    }
    private static func text(_ s: String, _ size: CGFloat, _ w: NSFont.Weight, _ color: CGColor, _ kern: CGFloat?) -> CTLine {
        let f = NSFont.monospacedDigitSystemFont(ofSize: size, weight: w)
        return CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f, .kern: kern ?? -0.012*size, NSAttributedString.Key(kCTForegroundColorAttributeName as String): color]))
    }
    static func wide(_ s: String, _ size: CGFloat = 16, _ w: NSFont.Weight = .semibold, kern: CGFloat? = nil) -> CGFloat { CGFloat(CTLineGetTypographicBounds(text(s, size, w, warm, kern), nil, nil, nil)) }
    /// Shortens the middle of long names, keeping the end (a file's type).
    static func fit(_ s: String, _ room: CGFloat, _ size: CGFloat, _ w: NSFont.Weight, end: Bool = false) -> String {
        if wide(s, size, w) <= room { return s }
        var n = s.count - 1
        while n > 2 { let tail = end ? 0 : min(5, n/2), t = s.prefix(n - tail).trimmingCharacters(in: .whitespaces) + "…" + s.suffix(tail); if wide(t, size, w) <= room { return t }; n -= 1 }
        return "…"
    }
    /// Breaks a sentence into lines that fit.
    static func lines(_ s: String, _ room: CGFloat, _ size: CGFloat, _ w: NSFont.Weight = .medium) -> [String] {
        s.split(separator: " ").reduce(into: [String]()) { l, word in if let e = l.last, wide(e + " " + word, size, w) <= room { l[l.count - 1] = e + " " + word } else { l.append(String(word)) } }
    }
    /// A record with the song's cover as its label, or a pair of eyes when there is no cover.
    static func record(_ r: CGFloat, _ cover: CGImage?, _ scale: CGFloat) -> CGImage? {
        image(CGSize(width: r*2, height: r*2), scale: scale) { c in
            let ring = { (q: CGFloat, w: CGFloat, k: CGColor) in c.setStrokeColor(k); c.setLineWidth(w); c.strokeEllipse(in: CGRect(x: r - q, y: r - q, width: q*2, height: q*2)) }, label = r*0.62, box = CGRect(x: r - label, y: r - label, width: label*2, height: label*2)
            c.O(r, r, r, rgb(0x232226)); ring(r - 0.6, 1.2, rgb(0x49464c)); for q in stride(from: label + 2.6, to: r - 2, by: 2.3) { ring(q, 0.8, rgb(0x343238)) }
            c.saveGState(); c.addEllipse(in: box); c.clip()
            if let i = cover { let w = CGFloat(i.width), h = CGFloat(i.height), k = label*2/min(w, h); c.picture(i, CGRect(x: r - w*k/2, y: r - h*k/2, width: w*k, height: h*k)) }
            else { c.setFillColor(rgb(0xff7a2b)); c.fill(box); for x in [-7, 7] as [CGFloat] { c.R(r + x - 2.6, r - 11, 5.2, 11, 2.6, warm) } }
            c.restoreGState(); ring(label, 1, rgb(0x000000, 0.45)); c.O(r, r, 2.6, ink); ring(2.6, 0.8, rgb(0xffffff, 0.35))
        }
    }
    /// The light on it, which stays put while the record turns.
    static func shine(_ r: CGFloat, _ scale: CGFloat) -> CGImage? {
        image(CGSize(width: r*2, height: r*2), scale: scale) { c in
            c.addEllipse(in: CGRect(x: 1.2, y: 1.2, width: r*2 - 2.4, height: r*2 - 2.4)); c.addEllipse(in: CGRect(x: r*0.38, y: r*0.38, width: r*1.24, height: r*1.24)); c.clip(using: .evenOdd); c.setShouldAntialias(false)
            for i in 0..<360 { let a = CGFloat(i) * .pi/180, u = cos(a + 0.9), v = pow(u*u, 9)*0.2; if v < 0.004 { continue }; c.setFillColor(rgb(0xffffff, v)); c.move(to: CGPoint(x: r, y: r)); c.addLine(to: CGPoint(x: r + cos(a)*r*1.1, y: r + sin(a)*r*1.1)); let e = a + .pi/180; c.addLine(to: CGPoint(x: r + cos(e)*r*1.1, y: r + sin(e)*r*1.1)); c.closePath(); c.fillPath() }
        }
    }
    enum Side { case left, middle, right }
    fileprivate static func line(_ s: String, _ size: CGFloat, _ w: NSFont.Weight, _ c: CGColor, _ k: CGFloat?) -> CTLine { text(s, size, w, c, k) }
}
extension CGContext {
    func T(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat = 17, _ w: NSFont.Weight = .medium, _ c: CGColor = Art.warm, _ a: Art.Side = .left, kern: CGFloat? = nil) {
        let l = Art.line(s, size, w, c, kern), n = CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil))
        textMatrix = CGAffineTransform(scaleX: 1, y: -1); textPosition = CGPoint(x: a == .left ? x : a == .right ? x - n : x - n/2, y: y); CTLineDraw(l, self)
    }
    func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ c: CGColor) {
        let k = min(r, w/2, h/2); setFillColor(c); addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: max(0, k), cornerHeight: max(0, k), transform: nil)); fillPath()
    }
    func L(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ c: CGColor = Art.warm, _ w: CGFloat = 2, dots: Bool = false) {
        saveGState(); setStrokeColor(c); setLineWidth(w); setLineCap(.round); if dots { setLineDash(phase: 0, lengths: [0, 10]) }
        move(to: CGPoint(x: x1, y: y1)); addLine(to: CGPoint(x: x2, y: y2)); strokePath(); restoreGState()
    }
    func O(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: CGColor) { setFillColor(c); fillEllipse(in: CGRect(x: x - r, y: y - r, width: r*2, height: r*2)) }
    func picture(_ i: CGImage, _ r: CGRect) { saveGState(); interpolationQuality = .high; translateBy(x: r.minX, y: r.maxY); scaleBy(x: 1, y: -1); draw(i, in: CGRect(origin: .zero, size: r.size)); restoreGState() }
    /// The cat that walks along the day.
    func cat(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        saveGState(); translateBy(x: x - 48*k, y: y - 58*k); scaleBy(x: k, y: k); setLineCap(.round); setLineJoin(.round); setStrokeColor(Art.warm); setFillColor(Art.warm)
        let p = { (x: CGFloat, y: CGFloat) in CGPoint(x: x, y: y) }
        setLineWidth(6); move(to: p(15, 31)); addCurve(to: p(9, 5), control1: p(4, 27), control2: p(3, 14)); strokePath()
        setLineWidth(20); move(to: p(22, 33)); addLine(to: p(58, 33)); strokePath()
        setLineWidth(7); for (a, b) in [(p(19, 38), p(14, 54.5)), (p(27, 40), p(31, 54.5)), (p(55, 40), p(50, 54.5)), (p(62, 38), p(68, 54.5))] { move(to: a); addLine(to: b) }; strokePath()
        move(to: p(61, 25)); addLine(to: p(61, 6)); addQuadCurve(to: p(64, 5), control: p(61, 3)); addLine(to: p(72, 11)); addQuadCurve(to: p(83, 11), control: p(77, 9.5)); addLine(to: p(91, 5)); addQuadCurve(to: p(94, 6), control: p(94, 3)); addLine(to: p(94, 24))
        addCurve(to: p(78, 37), control1: p(94, 33), control2: p(87, 37)); addCurve(to: p(61, 25), control1: p(69, 37), control2: p(61, 34)); fillPath()
        setStrokeColor(Art.ink); setLineWidth(2.3); for a in [72.5, 83.5] as [CGFloat] { move(to: p(a, 21)); addQuadCurve(to: p(a + 5, 21), control: p(a + 2.5, 18)) }; strokePath(); restoreGState()
    }
}

/// How the eyes look.
enum Eyes: String, CaseIterable {
    case pill, round, cat, square, dash
    var name: String { ["Tall", "Round", "Cat", "Square", "Wide"][Eyes.allCases.firstIndex(of: self)!] }
    var box: (w: CGFloat, h: CGFloat, r: CGFloat) { switch self { case .pill: return (14, 30, 7); case .round: return (23, 23, 11.5); case .cat: return (25, 27, 12.5); case .square: return (19, 22, 4.5); case .dash: return (23, 11, 5.5) } }
    var gap: CGFloat { switch self { case .pill, .square: return 17; case .round, .dash: return 18; case .cat: return 19 } }
    func still(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ color: CGColor) {
        for i in [-1, 1] as [CGFloat] { let X = x + i*gap*s; c.R(X - box.w*s/2, y - box.h*s/2, box.w*s, box.h*s, box.r*s, color); if self == .cat { c.R(X - 2.2*s, y - 8*s, 4.4*s, 16*s, 2.2*s, Art.ink) } }
    }
}
