import Foundation

public enum GameMode: String, CaseIterable, Codable, Sendable {
    case char = "char"
    case word = "word"
    case idiom = "idiom"

    public var titleZH: String {
        switch self {
        case .char: return "单字"
        case .word: return "词语"
        case .idiom: return "成语"
        }
    }

    public var titleEN: String {
        switch self {
        case .char: return "Radicals"
        case .word: return "Words"
        case .idiom: return "Idioms"
        }
    }
}

public struct ExamLevel: Equatable, Identifiable, Sendable {
    public let id: Int
    public let nameZH: String
    public let nameEN: String
    public let subtitleZH: String
    public let fallSpeed: Double
    public let spawnInterval: Double
    public let foeMaxHP: Int
    public let shaRate: Double
    public let dropPenalty: Int
    public let showPreviewChar: Bool
    public let showHintGlow: Bool

    public static let all: [ExamLevel] = [
        ExamLevel(id: 0, nameZH: "蒙学", nameEN: "Novice",  subtitleZH: "常用部件，落得慢，提示全开", fallSpeed: 0.80, spawnInterval: 1.05, foeMaxHP: 190, shaRate: 0.50, dropPenalty: 1, showPreviewChar: true,  showHintGlow: true),
        ExamLevel(id: 1, nameZH: "童试", nameEN: "Scholar", subtitleZH: "部件稍多，预览成字",         fallSpeed: 0.95, spawnInterval: 0.90, foeMaxHP: 280, shaRate: 0.85, dropPenalty: 1, showPreviewChar: true,  showHintGlow: true),
        ExamLevel(id: 2, nameZH: "乡试", nameEN: "County",  subtitleZH: "四分之一生僻，只亮灯不报字", fallSpeed: 1.10, spawnInterval: 0.78, foeMaxHP: 410, shaRate: 1.15, dropPenalty: 2, showPreviewChar: false, showHintGlow: true),
        ExamLevel(id: 3, nameZH: "会试", nameEN: "Capital", subtitleZH: "三成多生僻，煞弹更密",       fallSpeed: 1.30, spawnInterval: 0.66, foeMaxHP: 560, shaRate: 1.50, dropPenalty: 2, showPreviewChar: false, showHintGlow: true),
        ExamLevel(id: 4, nameZH: "殿试", nameEN: "Palace",  subtitleZH: "四成四生僻，全凭功底",       fallSpeed: 1.45, spawnInterval: 0.60, foeMaxHP: 660, shaRate: 1.80, dropPenalty: 3, showPreviewChar: false, showHintGlow: false),
    ]
}

public struct PlayerSave: Codable, Equatable, Sendable {
    public var seenCounts: [String: Int] = [:]
    public var bestTimeByLevel: [Int: Double] = [:]
    public var totalPlays: Int = 0
    public var dailyLastDate: String = ""
    public var dailyStreak: Int = 0

    public init() {}

    public mutating func record(forged: [CharacterEntry], levelID: Int, won: Bool, duration: Double, isDaily: Bool, dateKey: String) -> Int {
        var newlyDiscovered = 0
        for item in forged {
            if seenCounts[item.char] == nil { newlyDiscovered += 1 }
            seenCounts[item.char, default: 0] += 1
        }
        totalPlays += 1
        if won {
            if let prev = bestTimeByLevel[levelID] {
                bestTimeByLevel[levelID] = min(prev, duration)
            } else {
                bestTimeByLevel[levelID] = duration
            }
        }
        if isDaily && won && dailyLastDate != dateKey {
            dailyStreak += 1
            dailyLastDate = dateKey
        }
        return newlyDiscovered
    }
}

public enum CastResult: Equatable, Sendable {
    case forged(CharacterEntry, StrikeOutcome, wordChain: String?)
    case misspell(penalty: Int)
    case emptyTray
}

/// Pure, testable game session state shared by SpriteKit and SwiftUI HUD.
public struct RadicalSession: Sendable {
    public let level: ExamLevel
    public let mode: GameMode
    public let pool: RadicalPool
    public let isDaily: Bool

    public var playerHP: Int = 100
    public let playerMaxHP: Int = 100
    public var foeHP: Int
    public let foeMaxHP: Int
    public var foeShield: FiveElement = .fire
    public var shieldBrokenRemaining: Double = 0

    public var tray: [String] = []
    public var trayCapacity: Int
    public var combo: Int = 0
    public var bestCombo: Int = 0
    public var forged: [CharacterEntry] = []
    public var lastForgedChar: String = ""
    public var wrongs: Int = 0
    public var misses: Int = 0
    public var elapsed: Double = 0
    public var isOver: Bool = false
    public var didWin: Bool = false

    public init(level: ExamLevel, mode: GameMode = .char, pool: RadicalPool, isDaily: Bool = false) {
        self.level = level
        self.mode = mode
        self.pool = pool
        self.isDaily = isDaily
        self.foeHP = level.foeMaxHP
        self.foeMaxHP = level.foeMaxHP
        self.trayCapacity = mode == .idiom ? 5 : 3
    }

    public mutating func catchRadical(_ radical: String) -> Bool {
        guard !isOver, tray.count < trayCapacity else { return false }
        tray.append(radical)
        return true
    }

    public mutating func wipeLast() -> String? {
        guard !isOver, !tray.isEmpty else { return nil }
        return tray.removeLast()
    }

    public mutating func cast(using lexicon: Lexicon) -> CastResult {
        guard !isOver else { return .emptyTray }
        guard !tray.isEmpty else { return .emptyTray }

        guard let pick = lexicon.bestPick(
            in: tray,
            foeShield: foeShield,
            shieldBroken: shieldBrokenRemaining > 0,
            combo: combo
        ) else {
            combo = 0
            wrongs += 1
            tray.removeAll()
            applyPlayerDamage(8)
            return .misspell(penalty: 8)
        }

        combo += 1
        bestCombo = max(bestCombo, combo)

        let chain = !lastForgedChar.isEmpty ? lexicon.formsWord(lastForgedChar, pick.entry.char) : nil
        let outcome = CombatMath.computeStrike(
            entry: pick.entry,
            combo: combo,
            foeShield: foeShield,
            shieldBroken: shieldBrokenRemaining > 0,
            isWordChain: chain != nil
        )

        // Remove only the radicals consumed by the forged character
        for idx in pick.indices.sorted(by: >) {
            tray.remove(at: idx)
        }

        // Apply element skill effects
        switch pick.entry.resolvedElement {
        case .wood:
            playerHP = min(playerMaxHP, playerHP + 6)
        case .heart:
            shieldBrokenRemaining = max(shieldBrokenRemaining, 3.0)
        default:
            break
        }

        forged.append(pick.entry)
        lastForgedChar = pick.entry.char
        applyFoeDamage(outcome.damage)
        return .forged(pick.entry, outcome, wordChain: chain)
    }

    public mutating func recordMiss() {
        guard !isOver else { return }
        misses += 1
        combo = 0
        lastForgedChar = ""
        applyPlayerDamage(level.dropPenalty)
    }

    public mutating func hitBySha() {
        guard !isOver else { return }
        combo = 0
        lastForgedChar = ""
        if !tray.isEmpty { _ = tray.removeLast() }
        applyPlayerDamage(12)
    }

    private mutating func applyPlayerDamage(_ amount: Int) {
        playerHP = max(0, playerHP - amount)
        if playerHP == 0 {
            isOver = true
            didWin = false
        }
    }

    private mutating func applyFoeDamage(_ amount: Int) {
        foeHP = max(0, foeHP - amount)
        if foeHP == 0 {
            isOver = true
            didWin = true
        }
    }
}
