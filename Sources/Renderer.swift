import AppKit
import CoreText
import IOSurface
import JavaScriptCore

struct Buddy: Identifiable, Hashable, Decodable {
    let name, desc, style: String
    var id: String { name }
}

/// Runs the character code (js/) and replays its drawing commands with Core Graphics.
final class Stage {
    static let shared = Stage()
    static let size = CGSize(width: 90, height: 66)
    let buddies: [Buddy]
    let styles: [String]
    private let js = JSContext()!
    private let frameFn: JSValue
    private let buffer: UnsafeMutablePointer<Double>
    private let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
    private var colors: [UInt32: CGColor] = [:]
    private var glyphs: [Int: (path: CGPath, width: CGFloat, middle: CGFloat)] = [:]
    private(set) var lastError: String?
    private var pictures: [Int: CGImage] = [:]

    /// A pixel picture kept by the character code (`TILES`), turned into an image the first time it is used.
    private func picture(_ id: Int, _ w: Int, _ h: Int) -> CGImage? {
        if let p = pictures[id] { return p }
        guard w > 0, h > 0, let v = js.objectForKeyedSubscript("TILES")?.objectForKeyedSubscript("\(id)"), v.isObject,
              JSObjectGetTypedArrayLength(js.jsGlobalContextRef, v.jsValueRef, nil) == w * h,
              let raw = JSObjectGetTypedArrayBytesPtr(js.jsGlobalContextRef, v.jsValueRef, nil),
              let data = CGDataProvider(data: Data(bytes: raw, count: w * h * 4) as CFData) else { return nil }
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        let p = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: srgb, bitmapInfo: info, provider: data, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        if pictures.count > 400 { pictures.removeAll() }
        pictures[id] = p
        return p
    }
    /// Pixel characters are drawn four times finer and scaled down, so they can move by less than one screen pixel.
    private static let fine: CGFloat = 4
    private let fineCtx: CGContext = {
        let w = Int(size.width * fine), h = Int(size.height * fine)
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: fine, y: -fine); c.setShouldAntialias(false); return c
    }()
    private static func snap(_ scale: CGFloat) -> CGFloat { scale < 3 ? fine : scale }
    private var lastCount = 0
    private(set) var savesBalanced = true
    var lastFrameIsFinite: Bool { UnsafeBufferPointer(start: buffer, count: lastCount).allSatisfy { $0.isFinite } }

    private init() {
        var problem: String?
        js.exceptionHandler = { _, e in problem = e?.toString(); NSLog("Battery Buddies script error: %@", problem ?? "") }
        if CommandLine.arguments.contains("--with-new") { js.evaluateScript("var WITH_NEW=true") }
        for f in ["canvas", "buddies", "app"] {
            guard let u = Bundle.main.url(forResource: f, withExtension: "js"), let s = try? String(contentsOf: u, encoding: .utf8) else { fatalError("Missing \(f).js") }
            js.evaluateScript(s, withSourceURL: u)
        }
        guard let data = js.objectForKeyedSubscript("BUDDIES")?.toString().data(using: .utf8),
              let list = try? JSONDecoder().decode([Buddy].self, from: data), !list.isEmpty else { fatalError("Characters failed to load: \(problem ?? "unknown")") }
        buddies = list
        styles = list.reduce(into: []) { if !$0.contains($1.style) { $0.append($1.style) } }
        frameFn = js.objectForKeyedSubscript("frame")
        let arr = js.objectForKeyedSubscript("BUF")!
        buffer = JSObjectGetTypedArrayBytesPtr(js.jsGlobalContextRef, arr.jsValueRef, nil)!.assumingMemoryBound(to: Double.self)
        js.exceptionHandler = { [weak self] _, e in self?.lastError = e?.toString(); NSLog("Battery Buddies script error: %@", e?.toString() ?? "") }
    }

    /// Gives back what the panel's small pictures needed. Called when it closes; anything still wanted is simply made again.
    func tidy() {
        js.evaluateScript("for(const k in SCENES)if(k.startsWith('thumb'))delete SCENES[k]"); pictures = [:]; colors = [:]
        JSGarbageCollect(js.jsGlobalContextRef); malloc_zone_pressure_relief(nil, 0)
    }
    /// `scene` keeps each on-screen copy's animation separate.
    func image(scene: String, buddy: String, dt: Double, battery s: BatteryState, dark: Bool, scale: CGFloat, mouse: CGPoint = .zero, snap: Bool = false) -> CGImage? {
        let n = Int(frameFn.call(withArguments: [scene, buddy, dt, s.level, s.charging ? 1 : 0, s.mood == .worried ? 1 : 0, dark, mouse.x, mouse.y, snap, Stage.snap(scale)])?.toInt32() ?? 0)
        let w = Int((Stage.size.width * scale).rounded()), h = Int((Stage.size.height * scale).rounded())
        guard n > 0, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                         bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: scale, y: -scale)
        lastCount = n
        replay(n, ctx)
        return ctx.makeImage()
    }

    /// Draws into a reusable GPU-shared surface. Returns nil if the frame is identical to the last one.
    func draw(into f: Frames, scene: String, buddy: String, dt: Double, battery s: BatteryState, dark: Bool, mouse: CGPoint, snap: Bool = false) -> IOSurface? {
        let n = Int(frameFn.call(withArguments: [scene, buddy, dt, s.level, s.charging ? 1 : 0, s.mood == .worried ? 1 : 0, dark, mouse.x, mouse.y, snap, Stage.snap(f.scale)])?.toInt32() ?? 0)
        guard n > 0 else { return nil }
        if n == f.last.count, f.last.withUnsafeBufferPointer({ memcmp($0.baseAddress!, buffer, n * 8) == 0 }) { return nil }
        guard let s = f.render({ replay(n, $0) }) else { return nil }
        f.last = Array(UnsafeBufferPointer(start: buffer, count: n))
        return s
    }

    private func color(_ v: Double) -> CGColor {
        let i = UInt32(v)
        if let c = colors[i] { return c }
        let c = makeColor(i); colors[i] = c; return c
    }
    private func makeColor(_ i: UInt32) -> CGColor {
        return CGColor(srgbRed: CGFloat(i >> 24)/255, green: CGFloat(i >> 16 & 255)/255, blue: CGFloat(i >> 8 & 255)/255, alpha: CGFloat(i & 255)/255)
    }

    private func replay(_ n: Int, _ ctx: CGContext) {
        let b = buffer
        var i = 0, m = CGAffineTransform.identity, stack: [CGAffineTransform] = [], path = CGMutablePath()
        // Shaded shapes are measured first, so only the area they cover is composited.
        var measuring = false, masked = false, area = CGRect.null
        var mark: (i: Int, m: CGAffineTransform, stack: [CGAffineTransform], path: CGMutablePath)?
        func next() -> CGFloat { defer { i += 1 }; return CGFloat(b[i]) }
        func pt() -> CGPoint { let x = next(), y = next(); return CGPoint(x: x, y: y) }
        func start(_ p: CGPoint) { if path.isEmpty { path.move(to: p, transform: m) } }
        /// Fills `p` (already in scene space) with the paint that follows in the buffer.
        func paint(_ p: CGPath, _ alpha: CGFloat) {
            let kind = Int(next())
            if measuring {
                if !masked, !p.isEmpty { area = area.union(p.boundingBoxOfPath) }
                if kind == 0 { i += 1 } else { i += kind == 1 ? 6 : 4; i += Int(b[i])*2 + 1 }
                return
            }
            ctx.setAlpha(max(0, min(1, alpha)))
            if kind == 0 { ctx.setFillColor(color(b[i])); i += 1; ctx.addPath(p); ctx.fillPath(); return }
            let c0 = pt(), r0 = kind == 1 ? next() : 0, c1 = pt(), r1 = kind == 1 ? next() : 0, count = Int(next())
            var cols: [CGColor] = [], locs: [CGFloat] = []
            for _ in 0..<count { locs.append(next()); cols.append(color(b[i])); i += 1 }
            guard !p.isEmpty, abs(m.a*m.d - m.b*m.c) > 1e-9, let g = CGGradient(colorsSpace: srgb, colors: cols as CFArray, locations: locs) else { return }
            ctx.saveGState(); ctx.addPath(p); ctx.clip(); ctx.concatenate(m)
            let o: CGGradientDrawingOptions = [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            if kind == 1 { ctx.drawRadialGradient(g, startCenter: c0, startRadius: r0, endCenter: c1, endRadius: r1, options: o) }
            else { ctx.drawLinearGradient(g, start: c0, end: c1, options: o) }
            ctx.restoreGState()
        }
        let soft = abs(ctx.ctm.a) < 3, whole = CGRect(origin: .zero, size: Stage.size)
        var dots = CGRect.null
        func showDots() {
            guard !dots.isNull else { return }
            let r = dots.insetBy(dx: -1, dy: -1).integral.intersection(whole), k = Stage.fine; dots = .null
            guard !r.isEmpty, let p = fineCtx.makeImage()?.cropping(to: CGRect(x: r.minX*k, y: r.minY*k, width: r.width*k, height: r.height*k)) else { return }
            ctx.saveGState(); ctx.setAlpha(1); ctx.translateBy(x: r.minX, y: r.maxY); ctx.scaleBy(x: 1, y: -1)
            ctx.interpolationQuality = .high; ctx.draw(p, in: CGRect(origin: .zero, size: r.size)); ctx.restoreGState()
            fineCtx.clear(whole)
        }
        defer { showDots() }
        while i < n {
            let op = Int(next())
            if op != 20 { showDots() }
            switch op {
            case 1: stack.append(m); if !measuring { ctx.saveGState() }
            case 2: if let t = stack.popLast() { m = t; if !measuring { ctx.restoreGState() } }
            case 3: let p = pt(); m = m.translatedBy(x: p.x, y: p.y)
            case 4: m = m.rotated(by: next())
            case 5: let p = pt(); m = m.scaledBy(x: p.x, y: p.y)
            case 6: path = CGMutablePath()
            case 7: path.move(to: pt(), transform: m)
            case 8: let p = pt(); if path.isEmpty { start(p) } else { path.addLine(to: p, transform: m) }
            case 9: let q = pt(), p = pt(); start(q); path.addQuadCurve(to: p, control: q, transform: m)
            case 10: let q = pt(), r = pt(), p = pt(); start(q); path.addCurve(to: p, control1: q, control2: r, transform: m)
            case 11:
                let c = pt(), r = pt(), rot = next(), a0 = next(), a1 = next()
                let t = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: rot).scaledBy(x: r.x, y: r.y).concatenating(m)
                path.addRelativeArc(center: .zero, radius: 1, startAngle: a0, delta: a1 - a0, transform: t)
            case 12: let o = pt(), s = pt(); path.addRect(CGRect(x: o.x, y: o.y, width: s.x, height: s.y), transform: m)
            case 13:
                let o = pt(), s = pt(), r = max(0, min(next(), s.x/2, s.y/2))
                if s.x > 0, s.y > 0 { path.addRoundedRect(in: CGRect(x: o.x, y: o.y, width: s.x, height: s.y), cornerWidth: r, cornerHeight: r, transform: m) }
            case 14: if !path.isEmpty { path.closeSubpath() }
            case 15: paint(path, next())
            case 16:
                let a = next(), w = next() * sqrt(abs(m.a*m.d - m.b*m.c)), cap = CGLineCap(rawValue: Int32(next()))!, join = CGLineJoin(rawValue: Int32(next()))!
                paint(path.isEmpty || w <= 0 ? CGMutablePath() : path.copy(strokingWithWidth: w, lineCap: cap, lineJoin: join, miterLimit: 10), a)
            case 17: if measuring { break }; if path.isEmpty { ctx.clip(to: .zero) } else { ctx.addPath(path); ctx.clip() }
            case 18: let a = next(), o = pt(), s = pt(); paint(CGPath(rect: CGRect(x: o.x, y: o.y, width: s.x, height: s.y), transform: &m), a)
            case 19:
                let a = next(), id = Int(next()), size = next(), o = pt(), centred = next() > 0, middle = next() > 0, sw = next()
                let g = glyph(id), k = size/100
                var t = CGAffineTransform(translationX: o.x - (centred ? g.width*k/2 : 0), y: o.y + (middle ? g.middle*k : 0)).scaledBy(x: k, y: -k).concatenating(m)
                let p = g.path.copy(using: &t) ?? CGMutablePath()
                paint(sw > 0 ? p.copy(strokingWithWidth: sw * sqrt(abs(m.a*m.d - m.b*m.c)), lineCap: .round, lineJoin: .round, miterLimit: 10) : p, a)
            case 20:
                if measuring { i += 6; break }
                if soft {
                    fineCtx.setAlpha(max(0, min(1, next()))); let r = CGRect(origin: pt(), size: CGSize(width: next(), height: next()))
                    fineCtx.setFillColor(color(b[i])); i += 1; fineCtx.fill(r); dots = dots.union(r); break
                }
                ctx.setAlpha(max(0, min(1, next()))); let o = pt(), s = pt(); ctx.setFillColor(color(b[i])); i += 1
                ctx.setShouldAntialias(false); ctx.fill(CGRect(x: o.x, y: o.y, width: s.x, height: s.y)); ctx.setShouldAntialias(true)
            case 21:
                if mark == nil { mark = (i, m, stack, path.mutableCopy()!); measuring = true; masked = false; area = .null; i += 1; break }
                mark = nil
                ctx.saveGState(); ctx.clip(to: area.isNull ? .zero : area.insetBy(dx: -1.5, dy: -1.5)); ctx.setAlpha(max(0, min(1, next()))); ctx.beginTransparencyLayer(auxiliaryInfo: nil)
            case 22: if measuring { masked = true; break }; ctx.setBlendMode(.sourceIn)
            case 23: if measuring { masked = true; break }; ctx.setBlendMode(.destinationOut)
            case 24:
                if measuring, let k = mark { measuring = false; i = k.i - 1; m = k.m; stack = k.stack; path = k.path; break }
                ctx.endTransparencyLayer(); ctx.restoreGState()
            case 25: let p = pt(), k = sqrt(abs(m.a*m.d - m.b*m.c)); m = m.concatenating(CGAffineTransform(translationX: p.x*k, y: p.y*k))
            case 26:
                let a = next(), id = Int(next()), o = pt(), w = Int(next()), h = Int(next()), q = next()
                if measuring { break }
                guard let p = picture(id, w, h) else { break }
                ctx.saveGState(); ctx.setAlpha(max(0, min(1, a))); ctx.concatenate(m)
                ctx.translateBy(x: o.x, y: o.y + CGFloat(h) * q); ctx.scaleBy(x: 1, y: -1)
                ctx.interpolationQuality = abs(ctx.ctm.a) * q < 2 ? .high : .none
                ctx.draw(p, in: CGRect(x: 0, y: 0, width: CGFloat(w) * q, height: CGFloat(h) * q)); ctx.restoreGState()
            default: NSLog("Unknown drawing command %d", op); return
            }
        }
        savesBalanced = stack.isEmpty
    }

    /// Text outlines at 100pt, cached. Keys look like "800|0|68": weight, hand-drawn font, text.
    private func glyph(_ id: Int) -> (path: CGPath, width: CGFloat, middle: CGFloat) {
        if let g = glyphs[id] { return g }
        let key = js.objectForKeyedSubscript("TEXTS")!.atIndex(id)!.toString()!.split(separator: "|", maxSplits: 2, omittingEmptySubsequences: false)
        let base = NSFont.systemFont(ofSize: 100, weight: .heavy)
        var font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 100) } ?? base
        if key[1] == "1", let hand = NSFont(name: "ChalkboardSE-Bold", size: 100) { font = hand }
        let l = CTLineCreateWithAttributedString(NSAttributedString(string: String(key[2]), attributes: [.font: font])), p = CGMutablePath()
        for run in CTLineGetGlyphRuns(l) as! [CTRun] {
            let f = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont
            for j in 0..<CTRunGetGlyphCount(run) {
                var g = CGGlyph(), o = CGPoint.zero
                CTRunGetGlyphs(run, CFRange(location: j, length: 1), &g); CTRunGetPositions(run, CFRange(location: j, length: 1), &o)
                if let q = CTFontCreatePathForGlyph(f, g, nil) { p.addPath(q, transform: CGAffineTransform(translationX: o.x, y: o.y)) }
            }
        }
        let r = (path: p as CGPath, width: CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil)), middle: (font.ascender + font.descender)/2)
        glyphs[id] = r
        return r
    }
}
