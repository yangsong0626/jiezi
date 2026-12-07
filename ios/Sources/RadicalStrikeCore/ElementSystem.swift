import Foundation

/// Five-element affinities and radical skill mappings matching 《接字斩妖》 rules.
public enum RadicalElement: String, CaseIterable, Codable, Hashable, Sendable {
    case water = "水"
    case fire = "火"
    case wood = "木"
    case metal = "金"
    case earth = "土"
    case heart = "心"
    case speech = "言"
    case sight = "视"
    case blade = "锐"
    case motion = "行"
    case neutral = "无"

    /// Canonical five-element group used for counter-cycle (相克) checks.
    public var fiveElement: FiveElement? {
        switch self {
        case .water, .speech: return .water
        case .fire, .heart: return .fire
        case .wood, .sight: return .wood
        case .metal, .blade: return .metal
        case .earth, .motion: return .earth
        case .neutral: return nil
        }
    }

    /// Colorblind-accessible graphic glyph paired with color in the UI.
    public var accessibleSymbol: String {
        switch fiveElement {
        case .water: return "≈"
        case .fire: return "△"
        case .wood: return "✦"
        case .metal: return "◇"
        case .earth: return "□"
        case nil: return "○"
        }
    }

    public var skillNameZH: String {
        switch self {
        case .water: return "玄波"
        case .fire: return "烈焰"
        case .wood: return "青芽"
        case .metal: return "金刃"
        case .earth: return "镇岳"
        case .heart: return "摄魂"
        case .speech: return "真言"
        case .sight: return "明瞳"
        case .blade: return "破甲"
        case .motion: return "疾步"
        case .neutral: return "拙笔"
        }
    }

    public var skillNameEN: String {
        switch self {
        case .water: return "Tide"
        case .fire: return "Ember"
        case .wood: return "Bloom"
        case .metal: return "Edge"
        case .earth: return "Quake"
        case .heart: return "Pierce"
        case .speech: return "Chant"
        case .sight: return "Clarity"
        case .blade: return "Sever"
        case .motion: return "Swift"
        case .neutral: return "Ink"
        }
    }

    public var ignoresShield: Bool {
        self == .metal || self == .blade
    }
}

public enum FiveElement: String, CaseIterable, Codable, Hashable, Sendable {
    case water = "水"
    case fire = "火"
    case wood = "木"
    case metal = "金"
    case earth = "土"

    /// Standard five-element overcoming cycle: 水克火, 火克金, 金克木, 木克土, 土克水.
    public var counters: FiveElement {
        switch self {
        case .water: return .fire
        case .fire: return .metal
        case .metal: return .wood
        case .wood: return .earth
        case .earth: return .water
        }
    }
}

public struct StrikeOutcome: Equatable, Sendable {
    public let damage: Int
    public let isCounter: Bool
    public let isResisted: Bool
    public let isRareBonus: Bool
    public let isHeavyThreePart: Bool
    public let shouldHitstop: Bool
}

public enum CombatMath {
    /// Computes elemental damage multiplier against the demon's active five-element shield.
    public static func elementMultiplier(
        element: RadicalElement,
        foeShield: FiveElement,
        shieldBroken: Bool
    ) -> (multiplier: Double, isCounter: Bool, isResisted: Bool) {
        if shieldBroken || element.ignoresShield {
            return (1.0, false, false)
        }
        guard let wx = element.fiveElement else {
            return (1.0, false, false)
        }
        if wx.counters == foeShield {
            return (1.6, true, false)
        }
        if foeShield.counters == wx {
            return (0.72, false, true)
        }
        return (1.0, false, false)
    }

    /// Computes final strike damage from character strokes, rarity tier, part count, combo, and shield.
    public static func computeStrike(
        entry: CharacterEntry,
        combo: Int,
        foeShield: FiveElement,
        shieldBroken: Bool,
        isWordChain: Bool = false
    ) -> StrikeOutcome {
        let base = Double(max(6, entry.strokes * 3))
        let tierMul: Double = entry.tier == 3 ? 1.7 : (entry.tier == 2 ? 1.25 : 1.0)
        let partMul: Double = entry.parts.count >= 3 ? 1.35 : 1.0
        let comboMul: Double = 1.0 + min(Double(max(0, combo - 1)) * 0.12, 0.84)
        let chainMul: Double = isWordChain ? 1.35 : 1.0
        let el = elementMultiplier(element: entry.resolvedElement, foeShield: foeShield, shieldBroken: shieldBroken)

        let raw = base * tierMul * partMul * comboMul * chainMul * el.multiplier
        let dmg = max(1, Int(raw.rounded()))
        let heavy = entry.parts.count >= 3
        let rare = entry.tier == 3
        let hitstop = el.isCounter || rare || heavy || dmg >= 38

        return StrikeOutcome(
            damage: dmg,
            isCounter: el.isCounter,
            isResisted: el.isResisted,
            isRareBonus: rare,
            isHeavyThreePart: heavy,
            shouldHitstop: hitstop
        )
    }
}
