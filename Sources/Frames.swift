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
        for _ in 0..<3 {
            guard width > 0, height > 0, let s = IOSurface(properties: [.width: width, .height: height, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA]),
                  let c = CGContext(data: s.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: s.bytesPerRow, space: space,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
            if let p = space.copyPropertyList() { IOSurfaceSetValue(s, kIOSurfaceColorSpace, p) }
            c.translateBy(x: 0, y: CGFloat(height)); c.scaleBy(x: scale, y: -scale)
            slots.append((s, c))
        }
    }
    func render(_ draw: (CGContext) -> Void) -> IOSurface {
        // use one the window server has finished with
        for _ in 0..<slots.count { turn = (turn + 1) % slots.count; if !slots[turn].surface.isInUse { break } }
        let (s, c) = slots[turn]
        s.lock(options: [], seed: nil)
        c.clear(CGRect(origin: .zero, size: Stage.size)); c.saveGState(); draw(c); c.restoreGState(); c.flush()
        s.unlock(options: [], seed: nil)
        return s
    }
}
