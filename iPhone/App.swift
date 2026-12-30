import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

@main
struct PhoneApp: App {
    var body: some Scene { WindowGroup { Panel().preferredColorScheme(.dark) } }
}

private let aqua = Color(red: 0.36, green: 0.91, blue: 0.79)
private let orange = Color(red: 1, green: 0.68, blue: 0.4)

struct Panel: View {
    @StateObject private var player = Player()
    @State private var picking = false
    @State private var seeking = false
    @State private var resume = false
    @AppStorage("bass") private var bass = 0.0
    @AppStorage("treble") private var treble = 0.0
    @AppStorage("wooferDB") private var wooferDB = 6.0
    @AppStorage("woofer") private var woofer = true
    @AppStorage("enabled") private var enabled = true

    private func time(_ seconds: Double) -> String {
        String(format: "%d:%02d", Int(seconds)/60, Int(seconds)%60)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                HStack {
                    Image(systemName: "waveform").foregroundStyle(aqua)
                    Text("Equalizer").font(.title2.bold())
                    Spacer()
                    Toggle("Equalizer", isOn: $enabled).labelsHidden()
                }
                Divider()
                HStack(spacing: 8) {
                    Dial(title: "Bass Boost", color: aqua, value: $bass, maximum: 18)
                    Dial(title: "Treble Boost", color: orange, value: $treble)
                }
                .opacity(enabled ? 1 : 0.6)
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
                .padding().background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
                transport
                Text(enabled ? "Drag a dial to adjust. Double-tap to reset." : "Equalizer bypassed")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .frame(maxWidth: 430).padding(.horizontal, 16).padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
        .background(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.055)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .tint(aqua)
        .onChange(of: [bass, treble, woofer ? wooferDB : 0, enabled ? 1 : 0], initial: true) {
            player.apply(bass, treble, woofer ? wooferDB : 0, enabled)
        }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.audio]) { result in
            do { player.load(try result.get()) } catch { player.error = error.localizedDescription }
        }
        .alert("Audio unavailable", isPresented: Binding(get: { !player.error.isEmpty }, set: { _ in player.error = "" })) {
            Button("OK") {}
        } message: { Text(player.error) }
        .onReceive(Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()) { _ in
            if !seeking { player.tick() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { note in
            if player.playing, note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue { player.pause() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { note in
            if player.playing, note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { player.pause() }
        }
    }

    private var transport: some View {
        VStack(spacing: 16) {
            Text(player.title.isEmpty ? "Choose a song from Files" : player.title)
                .font(.headline).lineLimit(1).truncationMode(.middle)
            if player.duration > 0 {
                Slider(value: $player.position, in: 0...player.duration) { editing in
                    seeking = editing
                    if editing {
                        resume = player.playing
                        if resume { player.pause() }
                    } else if resume { player.play() }
                }.accessibilityLabel("Playback position")
                HStack { Text(time(player.position)); Spacer(); Text(time(player.duration)) }
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                Button {
                    if player.playing { player.pause() } else { player.play() }
                } label: {
                    Image(systemName: player.playing ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 56))
                }.accessibilityLabel(player.playing ? "Pause" : "Play")
            }
            Button { picking = true } label: {
                Label("Open audio", systemImage: "folder").font(.headline).padding(8)
            }.buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity).padding(20)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22))
    }
}
