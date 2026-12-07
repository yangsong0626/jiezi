#if canImport(CoreHaptics) && canImport(UIKit)
import CoreHaptics
import UIKit
import RadicalStrikeCore

/// Apple Core Haptics tactile engine delivering distinct material feel per radical element.
final class HapticsEngine {
    static let shared = HapticsEngine()

    var isEnabled: Bool = true
    private var engine: CHHapticEngine?
    private let supportsHaptics: Bool

    private init() {
        supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        prepare()
    }

    func prepare() {
        guard supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            engine?.resetHandler = { [weak self] in
                try? self?.engine?.start()
            }
            try engine?.start()
        } catch {
            engine = nil
        }
    }

    func playCatch(element: RadicalElement, isRare: Bool) {
        guard isEnabled else { return }
        if !supportsHaptics {
            UIImpactFeedbackGenerator(style: isRare ? .medium : .light).impactOccurred()
            return
        }
        let sharpness: Float
        let intensity: Float
        switch element.fiveElement {
        case .water: sharpness = 0.75; intensity = 0.45
        case .metal: sharpness = 0.95; intensity = 0.60
        case .wood:  sharpness = 0.30; intensity = 0.50
        case .fire:  sharpness = 0.65; intensity = 0.55
        case .earth: sharpness = 0.20; intensity = 0.65
        case nil:    sharpness = 0.45; intensity = 0.45
        }
        var events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                ],
                relativeTime: 0
            )
        ]
        if isRare {
            events.append(
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.75),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
                    ],
                    relativeTime: 0.055
                )
            )
        }
        play(events)
    }

    /// 40ms anticipation swell followed by crisp brush-strike impact.
    func playStrike(heavy: Bool) {
        guard isEnabled else { return }
        if !supportsHaptics {
            UIImpactFeedbackGenerator(style: heavy ? .heavy : .medium).impactOccurred()
            return
        }
        var events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.32),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.40)
                ],
                relativeTime: 0,
                duration: 0.045
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: heavy ? 1.0 : 0.72),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: heavy ? 0.85 : 0.60)
                ],
                relativeTime: 0.055
            )
        ]
        if heavy {
            events.append(
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.45)
                    ],
                    relativeTime: 0.115
                )
            )
        }
        play(events)
    }

    func playError() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    func playVictory() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func play(_ events: [CHHapticEvent]) {
        guard let engine else { return }
        do {
            try engine.start()
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            // Gracefully ignore transient engine errors
        }
    }
}
#endif
