import Foundation

public struct ComponentInfo: Codable, Equatable, Sendable {
    public let strokes: Int
    public let element: String
}

public struct CharacterEntry: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String { char }
    public let char: String
    public let parts: [String]
    public let tier: Int
    public let element: String
    public let strokes: Int
    public let pinyin: String

    public var resolvedElement: RadicalElement {
        RadicalElement(rawValue: element) ?? .neutral
    }

    public var canonicalKey: String {
        Lexicon.canonicalKey(parts)
    }
}

public struct IdiomEntry: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String { word }
    public let word: String
    public let pinyin: String
    public let definition: String
}

public struct RadicalPool: Codable, Equatable, Sendable {
    public let level: Int
    public let components: [String]
}

public struct LexiconPayload: Codable, Sendable {
    public let version: Int
    public let license: String
    public let components: [String: ComponentInfo]
    public let characters: [CharacterEntry]
    public let words: [String]
    public let idioms: [IdiomEntry]
    public let sets: [RadicalPool]
}

public enum ChineseScript: String, CaseIterable, Codable, Sendable {
    case simplified = "hans"
    case traditional = "hant"

    public var resourceName: String {
        self == .traditional ? "lexicon_hant" : "lexicon"
    }

    public var speechLanguage: String {
        self == .traditional ? "zh-TW" : "zh-CN"
    }

    public var toggleLabel: String {
        self == .traditional ? "繁體" : "简体"
    }

    public static var systemDefault: ChineseScript {
        let first = Locale.preferredLanguages.first?.lowercased() ?? ""
        if first.contains("hant") || first.contains("zh-tw") || first.contains("zh-hk") || first.contains("zh-mo") {
            return .traditional
        }
        return .simplified
    }
}

/// Clean-room lexicon engine supporting multiset radical lookup, exact-first + radical-variant fallback, and word/idiom validation.
public final class Lexicon: @unchecked Sendable {
    public static let radicalNormMap: [String: String] = [
        "亻": "人", "刂": "刀", "氵": "水", "扌": "手", "忄": "心", "灬": "火",
        "犭": "犬", "讠": "言", "钅": "金", "饣": "食", "衤": "衣", "礻": "示", "囗": "口",
        "糹": "糸", "飠": "食"
    ]

    public let components: [String: ComponentInfo]
    public let characters: [CharacterEntry]
    public let uniqueCharacters: [CharacterEntry]
    public let words: Set<String>
    public let idioms: [IdiomEntry]
    public let sets: [RadicalPool]

    private let byKey: [String: [CharacterEntry]]
    private let softByKey: [String: [CharacterEntry]]
    private let byChar: [String: CharacterEntry]

    public init(payload: LexiconPayload) {
        self.components = payload.components
        self.characters = payload.characters
        self.words = Set(payload.words)
        self.idioms = payload.idioms
        self.sets = payload.sets

        var keyMap: [String: [CharacterEntry]] = [:]
        var softMap: [String: [CharacterEntry]] = [:]
        var charMap: [String: CharacterEntry] = [:]
        var uniq: [CharacterEntry] = []
        var seen: Set<String> = []
        for c in payload.characters {
            if !seen.contains(c.char) {
                seen.insert(c.char)
                uniq.append(c)
                charMap[c.char] = c
            }
            let k = Lexicon.canonicalKey(c.parts)
            keyMap[k, default: []].append(c)
            let nk = Lexicon.normalizedKey(c.parts)
            softMap[nk, default: []].append(c)
        }
        self.uniqueCharacters = uniq
        self.byKey = keyMap
        self.softByKey = softMap
        self.byChar = charMap
    }

    public static func loadBundled(script: ChineseScript = .simplified, from bundle: Bundle? = nil) throws -> Lexicon {
        #if SWIFT_PACKAGE
        let targetBundle = bundle ?? Bundle.module
        #else
        let targetBundle = bundle ?? Bundle.main
        #endif
        guard let url = targetBundle.url(forResource: script.resourceName, withExtension: "json") else {
            throw NSError(domain: "RadicalStrikeCore", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing \(script.resourceName).json resource"])
        }
        let data = try Data(contentsOf: url)
        let payload = try JSONDecoder().decode(LexiconPayload.self, from: data)
        return Lexicon(payload: payload)
    }

    public static func canonicalKey(_ parts: [String]) -> String {
        parts.sorted().joined()
    }

    public static func normalizeRadical(_ part: String) -> String {
        radicalNormMap[part] ?? part
    }

    public static func normalizedKey(_ parts: [String]) -> String {
        parts.map { normalizeRadical($0) }.sorted().joined()
    }

    /// Returns exact matches first; if none exist, falls back to variant-radical soft matches.
    public func matches(parts: [String]) -> (entries: [CharacterEntry], isExact: Bool) {
        guard parts.count >= 2 else { return ([], false) }
        if let exact = byKey[Lexicon.canonicalKey(parts)], !exact.isEmpty {
            return (exact, true)
        }
        if let soft = softByKey[Lexicon.normalizedKey(parts)], !soft.isEmpty {
            return (soft, false)
        }
        return ([], false)
    }

    public func match(parts: [String]) -> CharacterEntry? {
        let result = matches(parts: parts)
        return result.entries.min { a, b in
            if a.tier != b.tier { return a.tier < b.tier }
            return a.parts.count < b.parts.count
        }
    }

    public func entry(for char: String) -> CharacterEntry? {
        byChar[char]
    }

    public func formsWord(_ first: String, _ second: String) -> String? {
        let forward = first + second
        if words.contains(forward) { return forward }
        let reverse = second + first
        if words.contains(reverse) { return reverse }
        return nil
    }

    /// Finds the highest-scoring valid character producible from any non-empty subset (size >= 2) of the tray.
    public func bestPick(
        in tray: [String],
        foeShield: FiveElement,
        shieldBroken: Bool,
        combo: Int
    ) -> (entry: CharacterEntry, indices: [Int], outcome: StrikeOutcome)? {
        let n = tray.count
        guard n >= 2 else { return nil }
        var best: (entry: CharacterEntry, indices: [Int], outcome: StrikeOutcome, isExact: Bool)?

        for mask in 1..<(1 << n) {
            if mask.nonzeroBitCount < 2 { continue }
            var idxs: [Int] = []
            var subset: [String] = []
            for i in 0..<n where (mask & (1 << i)) != 0 {
                idxs.append(i)
                subset.append(tray[i])
            }
            let found = matches(parts: subset)
            guard !found.entries.isEmpty else { continue }
            for hit in found.entries {
                let outcome = CombatMath.computeStrike(
                    entry: hit,
                    combo: max(1, combo + 1),
                    foeShield: foeShield,
                    shieldBroken: shieldBroken
                )
                if let cur = best {
                    if outcome.damage > cur.outcome.damage ||
                        (outcome.damage == cur.outcome.damage && (
                            idxs.count > cur.indices.count ||
                            (idxs.count == cur.indices.count && found.isExact && !cur.isExact)
                        )) {
                        best = (hit, idxs, outcome, found.isExact)
                    }
                } else {
                    best = (hit, idxs, outcome, found.isExact)
                }
            }
        }
        guard let best else { return nil }
        return (best.entry, best.indices, best.outcome)
    }

    /// Returns all radicals that can complete a character when combined with the current tray contents (including variant equivalence).
    public func wantedRadicals(in tray: [String], pool: RadicalPool, trayCapacity: Int) -> Set<String> {
        guard tray.count < trayCapacity else { return [] }
        let normPoolSet = Set(pool.components.map { Lexicon.normalizeRadical($0) })
        let poolChars = characters.filter { $0.parts.allSatisfy { normPoolSet.contains(Lexicon.normalizeRadical($0)) } }
        let normTray = tray.map { Lexicon.normalizeRadical($0) }
        var wantNorm: Set<String> = []

        let n = normTray.count
        for ch in poolChars {
            for mask in 0..<(1 << n) {
                let usedCount = mask.nonzeroBitCount
                guard ch.parts.count == usedCount + 1 else { continue }
                var remaining = ch.parts.map { Lexicon.normalizeRadical($0) }
                var ok = true
                for i in 0..<n where (mask & (1 << i)) != 0 {
                    if let pos = remaining.firstIndex(of: normTray[i]) {
                        remaining.remove(at: pos)
                    } else {
                        ok = false
                        break
                    }
                }
                if ok, remaining.count == 1 {
                    wantNorm.insert(remaining[0])
                }
            }
        }
        return Set(pool.components.filter { wantNorm.contains(Lexicon.normalizeRadical($0)) })
    }

    public func pools(forLevel level: Int) -> [RadicalPool] {
        let filtered = sets.filter { $0.level == level }
        return filtered.isEmpty ? sets : filtered
    }
}
