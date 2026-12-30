import AVFoundation
import SwiftUI

@MainActor
final class Player: ObservableObject {
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let eq = AVAudioUnitEQ(numberOfBands: 3)
    private let limiter = AVAudioUnitEffect(audioComponentDescription:
        AudioComponentDescription(componentType: kAudioUnitType_Effect,
                                  componentSubType: kAudioUnitSubType_PeakLimiter,
                                  componentManufacturer: kAudioUnitManufacturer_Apple,
                                  componentFlags: 0, componentFlagsMask: 0))
    private var file: AVAudioFile?
    private var scopedURL: URL?
    private var generation = 0
    private var offset = 0.0
    @Published var title = ""
    @Published var playing = false
    @Published var duration = 0.0
    @Published var position = 0.0
    @Published var error = ""

    init() {
        engine.attach(node)
        engine.attach(eq)
        engine.attach(limiter)
        limiter.bypass = false
        let types: [AVAudioUnitEQFilterType] = [.lowShelf, .highShelf, .parametric]
        let frequencies: [Float] = [150, 4500, 60]
        for (index, band) in eq.bands.enumerated() {
            band.filterType = types[index]
            band.frequency = frequencies[index]
            band.bandwidth = 1.4
            band.bypass = false
        }
    }

    func apply(_ bass: Double, _ treble: Double, _ woofer: Double, _ enabled: Bool) {
        eq.bands[0].gain = Float(bass)
        eq.bands[1].gain = Float(treble)
        eq.bands[2].gain = Float(woofer)
        eq.bypass = !enabled
    }

    func load(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        do {
            let next = try AVAudioFile(forReading: url)
            guard next.length > 0, next.length <= Int64(UInt32.max),
                  next.processingFormat.channelCount <= 2 else {
                throw CocoaError(.fileReadUnsupportedScheme)
            }
            pause()
            engine.stop()
            engine.disconnectNodeOutput(node)
            let format = next.processingFormat
            engine.connect(node, to: eq, format: format)
            engine.connect(eq, to: limiter, format: format)
            engine.connect(limiter, to: engine.mainMixerNode, format: format)
            file = next
            scopedURL?.stopAccessingSecurityScopedResource()
            scopedURL = scoped ? url : nil
            title = url.deletingPathExtension().lastPathComponent
            duration = Double(next.length) / next.processingFormat.sampleRate
            position = 0
            play()
        } catch {
            if scoped { url.stopAccessingSecurityScopedResource() }
            self.error = "Choose a playable mono or stereo file, such as MP3, WAV or M4A."
        }
    }

    func play() {
        guard let file else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback)
            try session.setActive(true)
            if !engine.isRunning { try engine.start() }
            let rate = file.processingFormat.sampleRate
            if position >= duration { position = 0 }
            let start = min(file.length - 1, Int64(position * rate))
            offset = Double(start) / rate
            generation += 1
            let id = generation
            node.scheduleSegment(file, startingFrame: start, frameCount: UInt32(file.length-start),
                                 at: nil, completionCallbackType: .dataPlayedBack) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.generation == id else { return }
                    self.pause()
                    self.position = 0
                }
            }
            node.play()
            playing = true
        } catch {
            self.error = error.localizedDescription
        }
    }

    func tick() {
        guard playing, let time = node.lastRenderTime, let elapsed = node.playerTime(forNodeTime: time) else { return }
        position = min(duration, offset + Double(elapsed.sampleTime)/elapsed.sampleRate)
    }

    func pause() {
        tick()
        generation += 1
        node.stop()
        engine.pause()
        playing = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
