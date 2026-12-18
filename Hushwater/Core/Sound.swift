import AVFoundation
import UIKit

@MainActor
final class Sound {
    static let shared = Sound()
    private var players: [String: AVAudioPlayer] = [:]
    private var ambient: AVAudioPlayer?

    private init() {
        // Ambient category: respects the silent switch and mixes with the user's music.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        for name in ["tap", "splash", "reel", "nibble", "bite", "snap", "win", "coin", "hammer", "bell"] {
            if let player = load(name) {
                player.prepareToPlay()
                players[name] = player
            }
        }
        ambient = load("water")
        ambient?.numberOfLoops = -1
        ambient?.volume = 0.35
    }

    private func load(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return nil }
        return try? AVAudioPlayer(contentsOf: url)
    }

    func play(_ name: String) {
        guard Store.shared.data.sound, let player = players[name] else { return }
        player.currentTime = 0
        player.play()
    }

    func refreshAmbient() {
        if Store.shared.data.sound {
            ambient?.play()
        } else {
            ambient?.pause()
        }
    }
}

@MainActor
enum Haptic {
    static func tap() {
        guard Store.shared.data.haptics else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    static func thump() {
        guard Store.shared.data.haptics else { return }
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }
    static func good() {
        guard Store.shared.data.haptics else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func bad() {
        guard Store.shared.data.haptics else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
