import AVFoundation

/// Every sound is worked out from sine waves and noise when it is first needed. There are no audio files.
@MainActor
enum Sound {
    enum Effect: CaseIterable { case tap, tick, build, clear, goal, story, launch, land }

    static var muted = false { didSet { update() } }
    static var isAwake = true { didSet { update() } }

    private static let rate = 44_100.0
    private static let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
    private static let engine = AVAudioEngine()
    private static let room = AVAudioUnitReverb()
    private static let choir = AVAudioMixerNode()      // the reverb has a single input, so the notes are mixed first
    private static var effects: [AVAudioPlayerNode] = [], notes: [AVAudioPlayerNode] = []
    private static var nextEffect = 0, nextNote = 0
    private static var cache: [Effect: AVAudioPCMBuffer] = [:]
    private static var toneCache: [Int: AVAudioPCMBuffer] = [:]
    private static var band: Task<Void, Never>?

    static func play(_ e: Effect) {
        guard ready() else { return }
        let b = cache[e] ?? make(e)
        cache[e] = b
        let p = effects[nextEffect % effects.count]
        nextEffect += 1
        p.stop()
        p.scheduleBuffer(b)
        p.play()
    }

    private static func update() {
        if muted || !isAwake {
            band?.cancel()
            band = nil
            engine.pause()
        } else { _ = ready() }
    }

    /// Starts the engine, or restarts it after a phone call has stopped it.
    private static func ready() -> Bool {
        guard !muted, isAwake else { return false }
        if engine.isRunning { return true }
        if effects.isEmpty {
            #if os(iOS)
            // Ambient follows the silent switch and leaves the player's own music alone.
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
            #endif
            engine.attach(room)
            engine.attach(choir)
            engine.connect(choir, to: room, format: format)
            room.loadFactoryPreset(.cathedral)
            room.wetDryMix = 55
            engine.connect(room, to: engine.mainMixerNode, format: nil)
            for _ in 0..<5 { let p = AVAudioPlayerNode(); engine.attach(p); engine.connect(p, to: engine.mainMixerNode, format: format); effects.append(p) }
            for _ in 0..<10 { let p = AVAudioPlayerNode(); engine.attach(p); engine.connect(p, to: choir, format: format); p.volume = 0.5; notes.append(p) }
        }
        do { try engine.start() } catch { return false }
        if band == nil { band = Task { await music() } }
        return true
    }

    // MARK: Music

    /// Slow chords with a few high notes wandering over them. It never repeats exactly and never ends.
    private static func music() async {
        let chords = [[38, 57, 62, 66], [43, 55, 62, 71], [35, 54, 62, 69], [40, 55, 64, 71], [45, 57, 61, 64], [43, 59, 62, 66]]
        let high = [74, 76, 78, 81, 83, 86]
        var k = 0
        while !Task.isCancelled {
            for n in chords[k] { tone(n, long: true) }
            for _ in 0..<4 {
                try? await Task.sleep(for: .milliseconds(1700 + Int.random(in: 0...500)))
                if Task.isCancelled { return }
                if Int.random(in: 0..<5) < 2 { tone(high.randomElement()!, long: false) }
            }
            k = (k + [1, 1, 2, 5].randomElement()!) % chords.count
        }
    }

    private static func tone(_ midi: Int, long: Bool) {
        guard engine.isRunning else { return }
        let key = long ? midi : -midi
        let b = toneCache[key] ?? {
            let f = 440 * pow(2, Double(midi - 69) / 12), length = long ? 10.0 : 3.5
            return render(length) { t in
                if long {
                    let env = min(1, t / 3) * min(1, (length - t) / 4)
                    return env * 0.055 * (sin(2 * .pi * f * t) + 0.5 * sin(2 * .pi * f * 1.003 * t) + 0.25 * sin(4 * .pi * f * t) * (0.6 + 0.4 * sin(t)))
                }
                return 0.07 * min(1, t * 80) * exp(-t * 1.8) * (sin(2 * .pi * f * t) + 0.3 * sin(6 * .pi * f * t) * exp(-t * 5))
            }
        }()
        toneCache[key] = b
        let p = notes[nextNote % notes.count]
        nextNote += 1
        p.stop()
        p.scheduleBuffer(b)
        p.play()
    }

    // MARK: Effects

    private static func render(_ seconds: Double, _ wave: (Double) -> Double) -> AVAudioPCMBuffer {
        let n = Int(seconds * rate), b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(n))!
        b.frameLength = AVAudioFrameCount(n)
        let out = b.floatChannelData![0]
        for i in 0..<n {
            let t = Double(i) / rate
            out[i] = Float(max(-1, min(1, wave(t) * min(1, (seconds - t) * 60))))
        }
        return b
    }

    private static func make(_ e: Effect) -> AVAudioPCMBuffer {
        func ping(_ f: Double, _ t: Double, _ decay: Double) -> Double { t < 0 ? 0 : sin(2 * .pi * f * t) * exp(-t * decay) * min(1, t * 400) }
        var low = 0.0, lower = 0.0
        /// Noise with the top taken off, for engines and dust.
        func rumble(_ k: Double) -> Double { low += (Double.random(in: -1...1) - low) * k; lower += (low - lower) * k; return lower / k.squareRoot() }
        switch e {
        case .tap: return render(0.08) { 0.16 * ping(880, $0, 60) }
        case .tick: return render(0.35) { 0.4 * (ping(440, $0, 14) + 0.4 * ping(880, $0, 20)) }
        case .build: return render(0.3) { t in 0.32 * ping(150 - 160 * t, t, 20) + 0.13 * ping(660, t - 0.05, 22) + 0.12 * rumble(0.3) * exp(-t * 40) }
        case .clear: return render(0.35) { t in 0.4 * rumble(0.12) * exp(-t * 11) }
        case .goal: return render(1.4) { t in [587.3, 740, 880, 1174.7].enumerated().reduce(0) { $0 + 0.14 * ping($1.element, t - Double($1.offset) * 0.09, 4) } }
        case .story: return render(1.8) { t in 0.17 * (ping(440, t, 3) + ping(659.3, t - 0.16, 3)) }
        case .launch: return render(4.5) { t in 0.65 * rumble(0.05 + 0.03 * min(1, t)) * min(1, t * 2.5) * min(1, (4.5 - t) / 2.5) }
        case .land: return render(4) { t in 0.7 * rumble(0.045) * min(1, t / 2) * (t < 2.8 ? 1 : exp(-(t - 2.8) * 5)) }
        }
    }
}
