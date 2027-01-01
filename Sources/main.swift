import AppKit

// `BatteryBuddies --sheet out.png` draws every character: on battery, charging, low (light) and the same three in dark.
if let i = CommandLine.arguments.firstIndex(of: "--sheet"), i + 1 < CommandLine.arguments.count {
    let all = Stage.shared.buddies, k: CGFloat = 2, w = Stage.size.width * k, h = Stage.size.height * k
    let states = [BatteryState(level: 68), BatteryState(level: 68, plugged: true, charging: true), BatteryState(level: 12)]
    let cols = 12, rows = all.count / 2
    let ctx = CGContext(data: nil, width: Int(w) * cols, height: Int(h) * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let t0 = ProcessInfo.processInfo.systemUptime; var frames = 0
    for (n, b) in all.enumerated() { for d in 0..<2 { for (j, s) in states.enumerated() {
        let r = CGRect(x: CGFloat((n % 2)*6 + d*3 + j) * w, y: CGFloat(rows - 1 - n/2) * h, width: w, height: h)
        ctx.setFillColor(d == 1 ? CGColor(srgbRed: 0.2, green: 0.19, blue: 0.28, alpha: 1) : CGColor(srgbRed: 0.87, green: 0.89, blue: 0.93, alpha: 1)); ctx.fill(r)
        var img: CGImage?
        for _ in 0..<40 { img = Stage.shared.image(scene: "s", buddy: b.name, dt: 0.05, battery: s, dark: d == 1, scale: k); frames += 1 }
        if let img { ctx.draw(img, in: r) } else { print("nothing drawn: \(b.name) \(j)") }
        if let e = Stage.shared.lastError { print("script error in \(b.name): \(e)"); exit(1) }
    } } }
    print("\(all.count) characters, \(String(format: "%.2f", (ProcessInfo.processInfo.systemUptime - t0)/Double(frames)*1000)) ms per frame")
    try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[i+1]))
    exit(0)
}

if CommandLine.arguments.contains("--clean-hold") { cleanHold() }
if CommandLine.arguments.contains("--clean-test") { _ = NSApplication.shared; cleanTest() }
if CommandLine.arguments.contains("--test") { runDrawingTests() }

// `--cost` prints the CPU time each character takes per menu bar frame.
if CommandLine.arguments.contains("--cost") {
    let f = Frames(scale: AppDelegate.zoom*2)!
    for b in Stage.shared.buddies {
        for charging in [false, true] {
            let s = BatteryState(level: 68, plugged: charging, charging: charging)
            // let pictures that repeat be kept first, as they are after a few seconds in the menu bar
            for _ in 0..<130 { _ = Stage.shared.draw(into: f, scene: "bar", buddy: b.name, dt: 0.165, battery: s, dark: true, mouse: .zero) }
            let t0 = clock()
            for _ in 0..<150 { _ = Stage.shared.draw(into: f, scene: "bar", buddy: b.name, dt: 1/60, battery: s, dark: true, mouse: .zero) }
            print(b.name, charging ? "charging" : "battery", String(format: "%.2f ms", Double(clock() - t0)/Double(CLOCKS_PER_SEC)/150*1000))
        }
    }
    exit(Stage.shared.lastError == nil ? 0 : 1)
}

// `--memory` prints what the panel's pictures cost, and what is left once it closes.
if CommandLine.arguments.contains("--memory") {
    func held() -> Double { var i = rusage_info_v6(); _ = withUnsafeMutablePointer(to: &i) { p in p.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(getpid(), RUSAGE_INFO_V6, $0) } }; return Double(i.ri_phys_footprint)/1048576 }
    let f = Frames(scale: AppDelegate.zoom*2)!, play = { for _ in 0..<300 { autoreleasepool { _ = Stage.shared.draw(into: f, scene: "bar", buddy: "Quartz", dt: 1/30, battery: BatteryState(level: 68), dark: true, mouse: .zero) } } }
    play(); print(String(format: "icon only %.1f MB", held()))
    for round in 1...3 {
        autoreleasepool { for d in [true, false] { for b in Stage.shared.buddies { _ = Panel.thumb(b, d) } } }
        let open = held(); autoreleasepool { Panel.thumbs = [:] }; let before = held()
        if !CommandLine.arguments.contains("--keep") { autoreleasepool { Stage.shared.tidy() } }; play()
        print(String(format: "round %d: panel open %.1f MB, closed %.1f MB, after tidying %.1f MB", round, open, before, held()))
    }
    exit(Stage.shared.lastError == nil ? 0 : 1)
}

// `--edges` lists characters with something solid outside the width the menu bar gives them.
if CommandLine.arguments.contains("--edges") {
    let k: CGFloat = 2, half = AppDelegate.slot / AppDelegate.zoom / 2
    for b in Stage.shared.buddies { for (j, s) in [BatteryState(level: 68), BatteryState(level: 100, plugged: true, charging: true), BatteryState(level: 12)].enumerated() {
        var worst = 0, reach: (CGFloat, CGFloat) = (99, 0)
        for _ in 0..<60 {
            guard let i = Stage.shared.image(scene: "bar", buddy: b.name, dt: 0.15, battery: s, dark: true, scale: k), let d = i.dataProvider?.data, let p = CFDataGetBytePtr(d) else { continue }
            var n = 0
            for y in 0..<i.height { for x in 0..<i.width where p[y*i.bytesPerRow + x*4 + 3] > 150 {
                let u = (CGFloat(x) + 0.5)/k; reach = (min(reach.0, u), max(reach.1, u)); if abs(u - 46) > half { n += 1 }
            } }
            worst = max(worst, n)
        }
        if worst > 0 { print(b.name, ["battery", "charging", "low"][j], "outside \(worst) dots, from \(reach.0) to \(reach.1), visible \(46 - half) to \(46 + half)") }
    } }
    exit(0)
}

// `--tops` prints the highest scene y each character reaches in the menu bar, and how much of it is above the screen's edge.
if CommandLine.arguments.contains("--tops") {
    let k: CGFloat = 2, edge = 29 - AppDelegate.middle(33, AppDelegate.zoom)/AppDelegate.zoom
    print("edge \(edge)")
    for b in Stage.shared.buddies {
        var top: CGFloat = 99, cut = 0, all = 0
        for s in [BatteryState(level: 68), BatteryState(level: 100, plugged: true, charging: true), BatteryState(level: 12)] { for _ in 0..<60 {
            guard let i = Stage.shared.image(scene: "bar", buddy: b.name, dt: 0.15, battery: s, dark: true, scale: k), let d = i.dataProvider?.data, let p = CFDataGetBytePtr(d) else { continue }
            for y in 0..<Int(19*k) { var n = 0; for x in 0..<i.width where p[y*i.bytesPerRow + x*4 + 3] > 150 { n += 1 }; all += n; let u = CGFloat(y)/k; if n > 2 { top = min(top, u) }; if u < edge { cut += n } }
        } }
        print(b.name, top, all == 0 ? 0 : cut*100/all)
    }
    exit(0)
}

// `--bar out.png` draws every character exactly as it sits in a 33pt menu bar, clipped at the top of the screen.
if let i = CommandLine.arguments.firstIndex(of: "--bar"), i + 1 < CommandLine.arguments.count {
    let only = i + 2 < CommandLine.arguments.count ? CommandLine.arguments[i+2] : ""
    let all = Stage.shared.buddies.filter { only.isEmpty || $0.style == only }, k = AppDelegate.zoom, z: CGFloat = 4, cw: CGFloat = 80, ch: CGFloat = 56
    let rows = (all.count + 1)/2
    let ctx = CGContext(data: nil, width: Int(cw*z)*6, height: Int(ch*z)*rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // add --light for the light version over a blue wallpaper
    let light = CommandLine.arguments.contains("--light")
    let states = [BatteryState(level: 68), BatteryState(level: 100, plugged: true, charging: true), BatteryState(level: 12)]
    for (n, b) in all.enumerated() { for (j, s) in states.enumerated() {
        let r = CGRect(x: CGFloat((n % 2)*3 + j)*cw*z, y: CGFloat(rows - 1 - n/2)*ch*z, width: cw*z - 4, height: ch*z - 4)
        ctx.setFillColor(CGColor(srgbRed: 0.42, green: 0.45, blue: 0.6, alpha: 1)); ctx.fill(r)
        ctx.setFillColor(light ? CGColor(srgbRed: 0.3, green: 0.48, blue: 0.68, alpha: 1) : CGColor(srgbRed: 0.16, green: 0.16, blue: 0.24, alpha: 1)); ctx.fill(CGRect(x: r.minX, y: r.maxY - 33*z, width: r.width, height: 33*z))
        var img: CGImage?
        for _ in 0..<40 { img = Stage.shared.image(scene: "bar", buddy: b.name, dt: 0.05, battery: s, dark: !light, scale: k*z) }
        // only the menu bar item's own width can be seen (scene x 46 is its middle)
        let slot = CGRect(x: r.minX + 6*z + (46*k - AppDelegate.slot/2)*z, y: r.minY, width: AppDelegate.slot*z, height: r.height)
        ctx.saveGState(); ctx.clip(to: r.intersection(slot))
        if let img { ctx.draw(img, in: CGRect(x: r.minX + 6*z, y: r.maxY - AppDelegate.middle(33, k)*z + 29*k*z - 66*k*z, width: 90*k*z, height: 66*k*z)) }
        ctx.restoreGState()
    } }
    if let e = Stage.shared.lastError { print("script error: \(e)"); exit(1) }
    try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[i+1]))
    exit(0)
}

// `--notch folder` draws the notch in every state to pictures, without showing it.
if let i = CommandLine.arguments.firstIndex(of: "--notch"), i + 1 < CommandLine.arguments.count { _ = NSApplication.shared; drawNotch(to: URL(fileURLWithPath: CommandLine.arguments[i+1])) }

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
