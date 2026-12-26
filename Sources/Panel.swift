import SwiftUI

enum Preview: String, CaseIterable { case now = "Now", charging = "Charging", low = "Low" }

/// The big animated picture at the top of the panel.
struct SceneView: NSViewRepresentable {
    static let size = CGSize(width: 332, height: 176)
    let preview: Preview, dark: Bool, buddy: String
    func makeNSView(context: Context) -> BuddyView {
        let v = BuddyView(scene: "panel", size: Self.size), w = Self.size.height * Stage.size.width / Stage.size.height
        v.artFrame = CGRect(x: ((Self.size.width - w)/2).rounded() + 4, y: 0, width: w, height: Self.size.height)
        return v
    }
    func updateNSView(_ v: BuddyView, context: Context) {
        let p = preview, d = dark, b = buddy
        v.dark = { d }; v.buddy = { b }
        v.state = {
            var s = Model.shared.battery
            if p == .charging { s.charging = true; s.plugged = true; s.level = 68 }
            if p == .low { s.charging = false; s.plugged = false; s.level = 12 }
            return s
        }
        v.tick()
    }
}

struct Panel: View {
    enum Page: String, CaseIterable { case characters = "Characters", settings = "Settings" }
    @ObservedObject var model = Model.shared
    @ObservedObject var login = LoginItem()
    @ObservedObject var saver = PowerSaver.shared
    @ObservedObject var lid = LidAwake.shared
    @ObservedObject var updater = Updater.shared
    @State private var preview = Preview.now
    @State var page = Page.characters
    /// The character under the pointer: shown big at the top before you choose it.
    @State private var hovered: String?
    @Environment(\.colorScheme) private var scheme
    static let gap = 6.0
    /// As tall as is useful, but always inside the screen.
    /// Ends halfway through a row, which shows there is more to scroll to.
    static var listHeight: CGFloat { CommandLine.arguments.contains("--tall") ? 1130 : min(358, max(180, (NSScreen.main?.visibleFrame.height ?? 800) - 440)) }

    static var thumbs: [String: NSImage] = [:]
    /// The part of the scene around the battery, so the character fills its tile.
    static let crop = CGRect(x: 2, y: 0, width: 86, height: 60)
    /// Wisp hides behind the battery half the time, so its picture is taken a little later.
    static func thumb(_ b: Buddy, _ dark: Bool) -> NSImage {
        let key = b.name + (dark ? "d" : "l")
        if let i = thumbs[key] { return i }
        guard let whole = Stage.shared.image(scene: "thumb" + key, buddy: b.name, dt: b.name == "Wisp" ? 4.7 : 1.3, battery: BatteryState(level: 68), dark: dark, scale: 2, snap: true) else { return NSImage() }
        let k = CGFloat(whole.width) / Stage.size.width, c = CGRect(x: crop.minX*k, y: crop.minY*k, width: crop.width*k, height: crop.height*k)
        let i = NSImage(cgImage: whole.cropping(to: c) ?? whole, size: crop.size); thumbs[key] = i; return i
    }
    /// What every character is drawn on, so light and dark ones both stand out.
    static func backdrop(_ dark: Bool) -> Color { dark ? Color(red: 0.17, green: 0.165, blue: 0.24) : Color(red: 0.86, green: 0.88, blue: 0.925) }

    var body: some View {
        let dark = scheme == .dark, name = hovered ?? model.buddy, shown = Stage.shared.buddies.first { $0.name == name }
        VStack(spacing: 10) {
            SceneView(preview: preview, dark: dark, buddy: name).frame(width: SceneView.size.width, height: SceneView.size.height)
                .background(Self.backdrop(dark))
                .overlay(alignment: .bottom) {
                    Picker("Preview", selection: $preview) { ForEach(Preview.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                        .pickerStyle(.segmented).labelsHidden().controlSize(.small).fixedSize().padding(.bottom, 8)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .accessibilityLabel("\(name), battery at \(model.battery.level) percent")
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(name).font(.system(.headline, design: .rounded)); Text(shown?.style ?? "").font(.caption).foregroundStyle(.secondary); Spacer()
                    Text("\(model.battery.level)% · \(model.battery.statusLine)").font(.callout).foregroundStyle(.secondary).monospacedDigit()
                }
                // always two lines tall, so nothing jumps while you look around
                Text(shown?.desc ?? "").font(.callout).foregroundStyle(.secondary).lineLimit(2, reservesSpace: true).frame(maxWidth: .infinity, alignment: .leading)
            }
            quick
            Picker("Page", selection: $page) { ForEach(Page.allCases, id: \.self) { Text($0 == .characters ? "\(Stage.shared.buddies.count) characters" : $0.rawValue).tag($0) } }.pickerStyle(.segmented).labelsHidden()
            Group { if page == .characters { characters(dark) } else { settings } }.frame(height: Self.listHeight)
        }.padding(14).frame(width: SceneView.size.width + 28)
    }

    // MARK: characters
    private func characters(_ dark: Bool) -> some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Self.gap), count: 4), alignment: .leading, spacing: Self.gap) {
                    ForEach(Stage.shared.styles.flatMap { s in Stage.shared.buddies.filter { $0.style == s } }) { b in tile(b, dark).id(b.name) }
                }.padding(.bottom, 14)
            }
            .mask(VStack(spacing: 0) { Color.black; LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 18) })
            .onAppear { let n = model.buddy; DispatchQueue.main.async { reader.scrollTo(n, anchor: .center) } }
        }
    }
    private func tile(_ b: Buddy, _ dark: Bool) -> some View {
        let on = model.buddy == b.name, over = hovered == b.name
        return Button { model.buddy = b.name } label: {
            VStack(spacing: 3) {
                Image(nsImage: Self.thumb(b, dark)).resizable().aspectRatio(contentMode: .fit)
                    .background(Self.backdrop(dark)).clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(on ? Color.accentColor : Color.primary.opacity(over ? 0.35 : 0), lineWidth: on ? 2 : 1))
                Text(b.name).font(.caption).fontWeight(on ? .semibold : .regular).foregroundStyle(on ? Color.primary : Color.secondary).lineLimit(1)
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityHint(b.desc).accessibilityAddTraits(on ? .isSelected : [])
        .onHover { inside in if inside { hovered = b.name } else if hovered == b.name { hovered = nil } }
    }

    // MARK: the two switches you use most
    @ViewBuilder private var quick: some View {
        HStack(spacing: 8) {
            switchTile("Battery Saver", saver.asking ? "Waiting for password…" : saver.on ? "On" : "Off", "leaf.fill", .green, saver.on, saver.busy) { saver.set(!saver.on) }
                .help("Your Mac’s Low Power Mode")
            switchTile("Lid closed", lid.asking ? "Waiting for password…" : lid.on ? "Stays on until \(LidAwake.lowest)%" : "Sleeps", "laptopcomputer", .orange, lid.on, lid.busy) { lid.set(!lid.on) }
                .help("Keeps your Mac working when you shut it. Stops under \(LidAwake.lowest)% or if it gets hot. Keep it somewhere with air around it, not in a bag.")
        }
        if let e = saver.error ?? lid.error { Text(e).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading) }
        else if !lid.on, let n = lid.note { Text(n).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading) }
    }
    private func switchTile(_ title: String, _ status: String, _ icon: String, _ color: Color, _ on: Bool, _ busy: Bool, _ flip: @escaping () -> Void) -> some View {
        Button(action: flip) {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundStyle(on ? Color.white : Color.secondary)
                    .frame(width: 30, height: 30).background(Circle().fill(on ? color : Color.primary.opacity(0.1)))
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.callout.weight(.semibold)); Text(status).font(.caption).foregroundStyle(.secondary)
                }.lineLimit(1)
                Spacer(minLength: 0)
            }.padding(8).background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.06))).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(busy)
        .accessibilityLabel(title).accessibilityValue(status).accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: settings
    private var settings: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    choice("Animation", $model.pace)
                    Text(model.pace.note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                row("Pause animation in Low Power Mode", $model.pauseLow)
                Divider()
                choice("Icon colour", $model.look).help("Auto follows your Mac’s light or dark mode.")
                row("Show a big one on the desktop", $model.desktop)
                row("Open at login", Binding(get: { login.on }, set: { login.set($0) }))
                if let e = login.error { Text(e).font(.caption).foregroundStyle(.red) }
                Divider()
                if Updater.canUpdate == nil { row("Update automatically", $updater.automatic) }
                HStack {
                    Text(Updater.canUpdate ?? "Version \(Updater.version). \(updater.status)").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    if Updater.canUpdate == nil { Button("Check now") { updater.check(byHand: true) }.controlSize(.small).disabled(updater.busy) }
                }
                Divider()
                if saver.installed && saver.current {
                    HStack(spacing: 4) {
                        Text("The two switches above need no password.").foregroundStyle(.secondary)
                        Button("Ask every time") { saver.forget() }.buttonStyle(.link).disabled(saver.busy || lid.on || lid.busy)
                    }.font(.caption)
                } else {
                    Text(saver.installed ? "The lid switch asks for your password once." : "The two switches above ask for your Mac password the first time only.").font(.caption).foregroundStyle(.secondary)
                }
                HStack {
                    Button("Hide Apple’s battery icon…") { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension")!) }
                        .help("Opens Menu Bar settings. Untick Battery there.")
                    Spacer(); Button("Quit") { NSApp.terminate(nil) }
                }
            }.padding(.top, 4).padding(.horizontal, 2)
        }
    }
    private func choice<T: Hashable & CaseIterable & RawRepresentable>(_ title: String, _ v: Binding<T>) -> some View where T.RawValue == String, T.AllCases: RandomAccessCollection {
        HStack {
            Text(title); Spacer()
            Picker(title, selection: v) { ForEach(T.allCases, id: \.self) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented).labelsHidden().fixedSize().controlSize(.small)
        }
    }
    private func row(_ title: String, _ on: Binding<Bool>) -> some View {
        HStack { Text(title); Spacer(); Toggle(title, isOn: on).labelsHidden().toggleStyle(.switch).controlSize(.small) }
    }
}
