import AppKit
import IOSurface

/// A few surfaces shared with the window server, used in turn, so frames are never copied or colour-converted on the CPU.
final class Frames {
    let width: Int, height: Int, scale: CGFloat
    var last: [Double] = []
    private var slots: [(surface: IOSurface, ctx: CGContext)] = []
    private var turn = 0
    init?(scale: CGFloat) {
        self.scale = scale
        width = Int((Stage.size.width * scale).rounded()); height = Int((Stage.size.height * scale).rounded())
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        for _ in 0..<5 {
            guard width > 0, height > 0, let s = IOSurface(properties: [.width: width, .height: height, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA]),
                  let c = CGContext(data: s.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: s.bytesPerRow, space: space,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
            if let p = space.copyPropertyList() { IOSurfaceSetValue(s, kIOSurfaceColorSpace, p) }
            c.translateBy(x: 0, y: CGFloat(height)); c.scaleBy(x: scale, y: -scale)
            slots.append((s, c))
        }
    }
    /// How often every surface was still on screen, and so a frame was left out.
    private(set) var skipped = 0
    /// Nil when the window server is still using all of them (it can hold on to several while desktops slide). Drawing into one of those would show half a picture.
    func render(_ draw: (CGContext) -> Void) -> IOSurface? {
        guard let free = (1...slots.count).map({ (turn + $0) % slots.count }).first(where: { !slots[$0].surface.isInUse }) else { skipped += 1; return nil }
        turn = free
        let (s, c) = slots[turn]
        s.lock(options: [], seed: nil)
        c.clear(CGRect(origin: .zero, size: Stage.size)); c.saveGState(); draw(c); c.restoreGState(); c.flush()
        s.unlock(options: [], seed: nil)
        return s
    }
}
