#if canImport(GameKit)
import Foundation
import GameKit
import RadicalStrikeCore

/// Manages Game Center leaderboards/achievements and zero-backend iCloud Key-Value sync.
@MainActor
final class PersistenceAndGameCenter: ObservableObject {
    @Published var save: PlayerSave = PlayerSave()
    @Published var isGameCenterAuthenticated: Bool = false

    private let localKey = "jiezi.ios.save.v1"
    private let cloud = NSUbiquitousKeyValueStore.default

    init() {
        load()
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.mergeFromCloud() }
        }
        cloud.synchronize()
    }

    func authenticateGameCenter() {
        GKLocalPlayer.local.authenticateHandler = { [weak self] _, error in
            Task { @MainActor in
                self?.isGameCenterAuthenticated = GKLocalPlayer.local.isAuthenticated && error == nil
            }
        }
    }

    func recordRun(forged: [CharacterEntry], levelID: Int, won: Bool, duration: Double, isDaily: Bool) -> Int {
        let dk = DailyChallenge.dateKey()
        let fresh = save.record(
            forged: forged,
            levelID: levelID,
            won: won,
            duration: duration,
            isDaily: isDaily,
            dateKey: dk
        )
        persist()
        if won && isGameCenterAuthenticated {
            let leaderboardID = isDaily ? "radical_strike.daily" : "radical_strike.level_\(levelID)"
            Task {
                try? await GKLeaderboard.submitScore(
                    Int(duration.rounded()),
                    context: 0,
                    player: GKLocalPlayer.local,
                    leaderboardIDs: [leaderboardID]
                )
            }
        }
        return fresh
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: localKey),
           let decoded = try? JSONDecoder().decode(PlayerSave.self, from: data) {
            save = decoded
        }
        mergeFromCloud()
    }

    private func mergeFromCloud() {
        guard let data = cloud.data(forKey: localKey),
              let remote = try? JSONDecoder().decode(PlayerSave.self, from: data) else { return }
        for (ch, cnt) in remote.seenCounts {
            save.seenCounts[ch] = max(save.seenCounts[ch] ?? 0, cnt)
        }
        for (lv, best) in remote.bestTimeByLevel {
            if let cur = save.bestTimeByLevel[lv] {
                save.bestTimeByLevel[lv] = min(cur, best)
            } else {
                save.bestTimeByLevel[lv] = best
            }
        }
        save.totalPlays = max(save.totalPlays, remote.totalPlays)
        if remote.dailyLastDate > save.dailyLastDate {
            save.dailyLastDate = remote.dailyLastDate
            save.dailyStreak = max(save.dailyStreak, remote.dailyStreak)
        }
        if let encoded = try? JSONEncoder().encode(save) {
            UserDefaults.standard.set(encoded, forKey: localKey)
        }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(save) else { return }
        UserDefaults.standard.set(data, forKey: localKey)
        cloud.set(data, forKey: localKey)
        cloud.synchronize()
    }
}
#endif
