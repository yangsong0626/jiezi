import Foundation

/// Deterministic FNV-1a + Mulberry32 daily seed engine for 「今日文试」 (Daily Challenge).
public struct DailyChallenge: Sendable {
    public static func dateKey(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 2026
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    public static func seed(for dateKey: String) -> UInt32 {
        var h: UInt32 = 2166136261
        for b in dateKey.utf8 {
            h ^= UInt32(b)
            h = h &* 16777619
        }
        return h
    }

    public static func poolIndex(for dateKey: String, poolCount: Int) -> Int {
        guard poolCount > 0 else { return 0 }
        return Int(seed(for: dateKey)) % poolCount
    }

    public static func formatShareCard(
        dateKey: String,
        won: Bool,
        forgedCount: Int,
        rareChars: [String],
        bestCombo: Int,
        durationSeconds: Int,
        streak: Int,
        codexCollected: Int,
        codexTotal: Int
    ) -> String {
        var lines: [String] = [
            "【接字斩妖 · 今日文试 \(dateKey)】",
            "\(won ? "✓ 斩妖成功" : "✗ 墨尽人亡") · 成字 \(forgedCount) · 连击 \(bestCombo) · \(durationSeconds)s"
        ]
        if !rareChars.isEmpty {
            lines.append("生僻兵器：\(rareChars.prefix(5).joined(separator: " "))")
        }
        let streakPart = streak > 0 ? " · 连破 \(streak) 日" : ""
        lines.append("朱砂字卷：\(codexCollected)/\(codexTotal)\(streakPart)")
        return lines.joined(separator: "\n")
    }
}

/// Deterministic PRNG so Daily Challenges produce reproducible radical streams.
public struct SeededRNG: RandomNumberGenerator, Sendable {
    private var state: UInt32

    public init(seed: UInt32) {
        self.state = seed == 0 ? 0x9E3779B9 : seed
    }

    public mutating func next() -> UInt64 {
        let hi = UInt64(nextUInt32()) << 32
        let lo = UInt64(nextUInt32())
        return hi | lo
    }

    private mutating func nextUInt32() -> UInt32 {
        state &+= 0x6D2B79F5
        var t = state
        t = (t ^ (t >> 15)) &* (t | 1)
        t ^= t &+ ((t ^ (t >> 7)) &* (t | 61))
        return t ^ (t >> 14)
    }
}
