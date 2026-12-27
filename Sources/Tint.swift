import AppKit

/// Three colours from a song's cover.
enum Tint {
    typealias RGB = (r: CGFloat, g: CGFloat, b: CGFloat)
    static let plain: [RGB] = [rgb(24, 0.83, 1), rgb(255, 0.5, 1), rgb(166, 0.74, 0.86)]
    static func rgb(_ hue: CGFloat, _ s: CGFloat, _ v: CGFloat) -> RGB {
        let h = (hue.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)/60, c = v*s, x = c*(1 - abs(h.truncatingRemainder(dividingBy: 2) - 1)), m = v - c
        let t: RGB = h < 1 ? (c, x, 0) : h < 2 ? (x, c, 0) : h < 3 ? (0, c, x) : h < 4 ? (0, x, c) : h < 5 ? (x, 0, c) : (c, 0, x); return (t.r + m, t.g + m, t.b + m)
    }
    static func hsv(_ c: RGB) -> (h: CGFloat, s: CGFloat, v: CGFloat) {
        let v = max(c.r, c.g, c.b), d = v - min(c.r, c.g, c.b); if d < 0.0001 { return (0, 0, v) }
        let h = v == c.r ? (c.g - c.b)/d : v == c.g ? 2 + (c.b - c.r)/d : 4 + (c.r - c.g)/d; return ((h < 0 ? h + 6 : h)*60, d/v, v)
    }
    static func colour(_ c: RGB, _ a: CGFloat = 1) -> CGColor { CGColor(srgbRed: c.r, green: c.g, blue: c.b, alpha: a) }
    /// The cover's strongest colours, brightened so they glow on black. Grey covers get cool, pale colours.
    static func colours(_ cover: CGImage?) -> [RGB] {
        guard let i = cover else { return plain }
        let n = 32; var px = [UInt8](repeating: 0, count: n*n*4)
        guard let c = CGContext(data: &px, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n*4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return plain }
        c.interpolationQuality = .medium; c.draw(i, in: CGRect(x: 0, y: 0, width: n, height: n))
        var bins = [(w: CGFloat, x: CGFloat, y: CGFloat, s: CGFloat)](repeating: (0, 0, 0, 0), count: 24)
        for k in 0..<n*n {
            let q = hsv((CGFloat(px[k*4])/255, CGFloat(px[k*4+1])/255, CGFloat(px[k*4+2])/255)); if q.s < 0.18 || q.v < 0.14 { continue }
            let w = q.s*q.s*q.v, b = min(23, Int(q.h/15)), a = q.h * .pi/180; bins[b].w += w; bins[b].x += cos(a)*w; bins[b].y += sin(a)*w; bins[b].s += q.s*w
        }
        let all = bins.reduce(0) { $0 + $1.w }; if all < CGFloat(n*n)*0.012 { return [rgb(214, 0.3, 1), rgb(250, 0.24, 0.95), rgb(190, 0.26, 0.92)] }
        var got: [(h: CGFloat, s: CGFloat)] = []
        for b in bins.sorted(by: { $0.w > $1.w }) where b.w > all*0.05 && got.count < 3 {
            let h = atan2(b.y, b.x)*180 / .pi, far = got.allSatisfy { g in let d = abs(g.h - h).truncatingRemainder(dividingBy: 360); return min(d, 360 - d) > 28 }; if far { got.append((h, b.s/b.w)) }
        }
        // a cover in one colour still gets three different ones
        let first = got[0]; if got.count < 2 { got.append((first.h + 34, first.s)) }; if got.count < 3 { got.append((first.h - 34, first.s*0.9)) }
        return got.map { rgb($0.h, min(0.88, max(0.55, $0.s)), 1) }
    }
}
