import SwiftUI

@main
struct EqualizerApp: App {
    var body: some Scene {
        Window("Equalizer", id: "main") {
            Panel().preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

private let aqua = Color(red: 0.36, green: 0.91, blue: 0.79)
private let orange = Color(red: 1, green: 0.68, blue: 0.4)

struct Panel: View {
    @State private var engine = Engine()
    @State private var active = false
    @State private var error = ""
    @AppStorage("bass") private var bass = 0.0
    @AppStorage("treble") private var treble = 0.0

    @AppStorage("wooferDB") private var wooferDB = 6.0
    @AppStorage("woofer") private var woofer = false

    func update() {
        engine.setBass(Float(bass), treble: Float(treble), woofer: woofer ? Float(wooferDB) : 0)
    }
    func stop() {
        engine.stop()
        active = false
    }
    func toggle() {
        if active { stop(); return }
        update()
        let code = engine.start()
        active = code == 0
        if !active {
            error = code == -2 ? "Select a stereo output in Sound settings." :
            "Allow system audio recording in Privacy & Security, then reopen Equalizer. Check your stereo output if this continues. (\(code))"
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            HStack(spacing: 10) {
                Image(systemName: "waveform").foregroundStyle(aqua)
                Text("Equalizer").font(.system(size: 19, weight: .semibold))
                Spacer()
                Toggle(active ? "On" : "Off", isOn: Binding(get: { active }, set: { _ in toggle() }))
                    .toggleStyle(.switch).tint(aqua).font(.callout).foregroundStyle(.secondary)
                    .accessibilityLabel("Equalizer")
            }
            Divider()
            HStack(spacing: 40) {
                Dial(title: "Bass Boost", color: aqua, value: $bass, maximum: 18)
                Dial(title: "Treble Boost", color: orange, value: $treble)
            }
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "hifispeaker.fill").foregroundStyle(woofer ? aqua : Color.secondary)
                    Text("Woofer").font(.headline)
                    Text("60 Hz").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text(String(format: "%+.1f dB", wooferDB)).monospacedDigit()
                        .foregroundStyle(woofer ? aqua : Color.secondary)
                    Toggle("Woofer", isOn: $woofer).labelsHidden().toggleStyle(.switch).tint(aqua)
                }
                HStack {
                    Text("0")
                    Slider(value: $wooferDB, in: 0...12, step: 0.5)
                        .tint(aqua).disabled(!woofer)
                        .accessibilityLabel("Woofer intensity")
                        .accessibilityValue(String(format: "%.1f decibels", wooferDB))
                    Text("+12")
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 14))
            Text(active ? "System audio  •  Drag to adjust" : "Turn on to apply boosts to system audio")
                .font(.callout).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 32).frame(width: 456).padding(.top, 12).padding(.bottom, 24)
        .background(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.085)], startPoint: .top, endPoint: .bottom))
        .onChange(of: [bass, treble, wooferDB]) { update() }
        .onChange(of: woofer) { update() }
        .onDisappear { stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in stop() }
        .onReceive(Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()) { _ in
            if active && engine.routeChanged() {
                stop()
                error = "The audio output changed or is unavailable. Select a stereo output and turn Equalizer on again."
            }
        }
        .alert("Equalizer is off", isPresented: Binding(get: { !error.isEmpty }, set: { _ in error = "" })) {
            Button("OK") { error = "" }
        } message: { Text(error) }
    }
}

struct Dial: View {
    let title: String
    let color: Color
    @Binding var value: Double
    var maximum: Double = 12
    @State private var origin: Double?
    @FocusState private var focused: Bool

    func adjust(_ amount: Double) {
        value = min(maximum, max(0, (amount * 2).rounded() / 2))
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(.system(size: 15, weight: .medium))
            ZStack {
                ForEach(0...48, id: \.self) { tick in
                    Capsule().fill(Double(tick) <= value * 48 / maximum ? color : Color.white.opacity(tick % 4 == 0 ? 0.52 : 0.2))
                        .frame(width: 2, height: tick % 4 == 0 ? 10 : 5)
                        .offset(y: -75)
                        .rotationEffect(.degrees(Double(tick) * 270 / 48 - 135))
                }
                Circle().fill(.black.opacity(0.8)).frame(width: 130, height: 130)
                    .shadow(color: .black.opacity(0.6), radius: 5, y: 5)
                Circle().fill(LinearGradient(colors: [Color(white: 0.31), Color(white: 0.16)], startPoint: .top, endPoint: .bottom))
                    .overlay(Circle().stroke(.white.opacity(0.18)))
                    .frame(width: 121, height: 121)
                Capsule().fill(color).frame(width: 4, height: 17)
                    .shadow(color: color.opacity(0.6), radius: 4)
                    .offset(y: -48).rotationEffect(.degrees(value * 270 / maximum - 135))
                Text(String(format: "%+.1f", value)).font(.system(size: 24, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Text("dB").font(.caption).foregroundStyle(.secondary).offset(y: 23)
                HStack { Text("0"); Spacer(); Text("+\(Int(maximum))") }.frame(width: 106)
                    .font(.caption).foregroundStyle(.secondary).offset(y: 70)
            }
            .frame(width: 164, height: 164)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 1).onChanged { drag in
                if origin == nil { origin = value }
                adjust((origin ?? value) + (drag.translation.width - drag.translation.height) * maximum / 144)
            }.onEnded { _ in origin = nil })
            .onTapGesture(count: 2) { value = 0 }
            .focusable().focused($focused).focusEffectDisabled()
            .overlay(Circle().stroke(focused ? color : .clear).frame(width: 126, height: 126))
            .onKeyPress(keys: [.upArrow, .rightArrow, .downArrow, .leftArrow]) { press in
                adjust(value + (press.key == .upArrow || press.key == .rightArrow ? 0.5 : -0.5))
                return .handled
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title).accessibilityValue("\(value) decibels")
            .accessibilityAdjustableAction { adjust(value + ($0 == .increment ? 0.5 : -0.5)) }
            .help("Drag up or right to boost. Double-click to reset.")
        }
    }
}
