import SwiftUI

/// Cleaning the keyboard: a dark screen with a countdown and a big Done button, while KeyGuard ignores the keys.
final class Cleaner: ObservableObject {
    static let shared = Cleaner()
    let keys = KeyGuard()
    @Published private(set) var left = 0
    @Published private(set) var back = false
    /// Why it didn't start, in words for the person using it.
    @Published private(set) var note: String?
    @Published private(set) var needsAccess = false
    private var covers: [Overlay] = [], timer: Timer?
    var on: Bool { keys.on || !covers.isEmpty }

    private init() { keys.ended = { [weak self] in self?.finish($0) } }
    func start() {
        guard !on else { return }; note = nil; needsAccess = false; back = false
        if let r = keys.start() {
            needsAccess = r == .permission
            switch r {
            case .permission: note = "Allow Battery Buddies in Accessibility, then try again."
            case .password: note = "A password box is open. Close it and try again."
            case .voiceOver: note = "VoiceOver needs the keyboard, so it stays on."
            case .locked: note = "Try again when your Mac is unlocked."
            case .failed: note = "In Accessibility, turn Battery Buddies off and on."; needsAccess = true
            }
            return
        }
        Edges.shared.log?("cleaning began"); Edges.shared.set(false); left = Int(KeyRules.length); show()
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in self?.tick() }; RunLoop.main.add(t, forMode: .common); timer = t
    }
    func done() { keys.stop(.done) }
    /// Asks macOS to list the app under Accessibility and opens that page.
    func askAccess() {
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    private func tick() {
        // the dark screen never outlives the cleaning
        if !keys.on { if !back { finish(.stopped) }; return }
        let s = Int(keys.left.rounded(.up)); if s != left { left = s }
    }
    private func finish(_ why: KeyRules.End) {
        Edges.shared.log?("cleaning ended: \(why)"); guard !covers.isEmpty, !back else { return }; timer?.invalidate(); timer = nil; Edges.shared.set(Model.shared.edges)
        if [.locked, .asleep, .noScreen, .password].contains(why) { hide(); return }
        back = true; NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [.announcement: "Your keyboard is back on", .priority: NSAccessibilityPriorityLevel.high.rawValue])
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in self?.hide() }
    }
    private func hide() { for c in covers { c.orderOut(nil) }; covers = []; back = false }
    final class First<V: View>: NSHostingView<V> { override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true } }
    private func show() {
        let here = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        covers = NSScreen.screens.map { s in
            let v: NSView = s == here ? First(rootView: CleanView(cleaner: self)) : First(rootView: Color.black); v.frame = NSRect(origin: .zero, size: s.frame.size)
            let p = Overlay(v, level: NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 2), clickThrough: false)
            p.isMovableByWindowBackground = false; p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]; p.setFrame(s.frame, display: true); p.orderFrontRegardless(); return p
        }
    }
}

struct CleanView: View {
    @ObservedObject var cleaner: Cleaner
    var left: Int?, back: Bool?, act: (() -> Void)?
    @State private var over = false
    private let warm = Color(red: 0.945, green: 0.933, blue: 0.91)
    var body: some View {
        let back = back ?? cleaner.back, left = left ?? cleaner.left
        ZStack {
            Color.black
            VStack(spacing: 0) {
                SceneView(preview: .now, dark: true, buddy: Model.shared.buddy).frame(width: SceneView.size.width, height: SceneView.size.height).accessibilityHidden(true)
                Text(back ? "Your keyboard is back" : "Your keyboard is off").font(.system(size: 34, weight: .semibold)).padding(.top, 22)
                Text(back ? "All clean." : "Wipe away. It comes back by itself in \(left) second\(left == 1 ? "" : "s").").font(.system(size: 17)).monospacedDigit().opacity(0.72).padding(.top, 8)
                Button { if let act { act() } else { cleaner.done() } } label: {
                    Text("Done").font(.system(size: 19, weight: .semibold)).foregroundStyle(.black).frame(width: 220, height: 56).background(Capsule().fill(over ? Color.white : warm)).contentShape(Capsule())
                }.buttonStyle(.plain).onHover { over = $0 }.padding(.top, 34).opacity(back ? 0 : 1).disabled(back)
                Text("Can’t click? Hold Esc for 3 seconds. The power button still works.").font(.system(size: 13)).opacity(back ? 0 : 0.6).padding(.top, 22)
            }.foregroundStyle(warm)
        }.ignoresSafeArea()
    }
}
