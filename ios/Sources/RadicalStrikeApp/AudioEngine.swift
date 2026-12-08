#if canImport(AVFoundation)
import AVFoundation
import RadicalStrikeCore

/// Zero-asset pentatonic guqin/chime synthesizer + Mandarin speech pronunciation.
final class AudioEngine {
    static let shared = AudioEngine()

    var soundEnabled: Bool = true
    var speechEnabled: Bool = true
    var speechLanguage: String = "zh-CN"

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let synthesizer = AVSpeechSynthesizer()
    private let format: AVAudioFormat

    // Chinese pentatonic scale (宫商角徵羽: C4..A5)
    private let pentatonic: [Double] = [
        261.63, 293.66, 329.63, 392.00, 440.00,
        523.25, 587.33, 659.25, 783.99, 880.00
    ]

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        try? engine.start()
        player.play()
    }

    func playCatch(isRare: Bool) {
        guard soundEnabled else { return }
        scheduleTone(freq: isRare ? 880.0 : 587.33, duration: 0.08, gain: 0.16, overtone: 0.25)
    }

    func playCast(combo: Int, element: RadicalElement) {
        guard soundEnabled else { return }
        let idx = min(max(0, combo - 1), pentatonic.count - 1)
        let f = pentatonic[idx]
        scheduleTone(freq: f, duration: 0.22, gain: 0.22, overtone: 0.35)
    }

    func playError() {
        guard soundEnabled else { return }
        scheduleTone(freq: 165.0, duration: 0.20, gain: 0.18, overtone: 0.1)
    }

    func playVictory() {
        guard soundEnabled else { return }
        for (i, freq) in [523.25, 587.33, 659.25, 783.99, 1046.5].enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.10) {
                self.scheduleTone(freq: freq, duration: 0.28, gain: 0.20, overtone: 0.30)
            }
        }
    }

    func speak(_ text: String) {
        guard speechEnabled, !text.isEmpty else { return }
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: speechLanguage)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.96
        synthesizer.speak(utterance)
    }

    private func scheduleTone(freq: Double, duration: Double, gain: Float, overtone: Float) {
        if !engine.isRunning { try? engine.start(); player.play() }
        let sr = format.sampleRate
        let frames = AVAudioFrameCount(max(1, Int(sr * duration)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channel = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frames
        for i in 0..<Int(frames) {
            let t = Double(i) / sr
            let attack = min(1.0, t / 0.006)
            let decay = exp(-t * (5.5 / duration))
            let env = Float(attack * decay) * gain
            let fundamental = Float(sin(2.0 * .pi * freq * t))
            let harmonic = Float(sin(2.0 * .pi * freq * 2.0 * t)) * overtone
            channel[i] = (fundamental + harmonic) * env
        }
        player.scheduleBuffer(buffer, completionHandler: nil)
    }
}
#endif
