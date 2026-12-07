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

/// Clean-room lexicon engine supporting multiset radical lookup, subset best-pick, and word/idiom validation.
public final class Lexicon: @unchecked Sendable {
    public let components: [String: ComponentInfo]
    public let characters: [CharacterEntry]
    public let words: Set<String>
    public let idioms: [IdiomEntry]
    public let sets: [RadicalPool]

    private let byKey: [String: CharacterEntry]
    private let byChar: [String: CharacterEntry]

    public init(payload: LexiconPayload) {
        self.components = payload.components
        self.characters = payload.characters
        self.words = Set(payload.words)
        self.idioms = payload.idioms
        self.sets = payload.sets

        var keyMap: [String: CharacterEntry] = [:]
        var charMap: [String: CharacterEntry] = [:]
        for c in payload.characters {
            charMap[c.char] = c
            let k = Lexicon.canonicalKey(c.parts)
            if let existing = keyMap[k] {
                if c.tier < existing.tier { keyMap[k] = c }
            } else {
                keyMap[k] = c
            }
        }
        self.byKey = keyMap
        self.byChar = charMap
    }

    public static func loadBundled(from bundle: Bundle? = nil) throws -> Lexicon {
        #if SWIFT_PACKAGE
        let targetBundle = bundle ?? Bundle.module
        #else
        let targetBundle = bundle ?? Bundle.main
        #endif
        guard let url = targetBundle.url(forResource: "lexicon", withExtension: "json") else {
            throw NSError(domain: "RadicalStrikeCore", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing lexicon.json resource"])
        }
        let data = try Data(contentsOf: url)
        let payload = try JSONDecoder().decode(LexiconPayload.self, from: data)
        return Lexicon(payload: payload)
    }

    public static func canonicalKey(_ parts: [String]) -> String {
        parts.sorted().joined()
    }

    public func match(parts: [String]) -> CharacterEntry? {
        guard parts.count >= 2 else { return nil }
        return byKey[Lexicon.canonicalKey(parts)]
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
        var best: (entry: CharacterEntry, indices: [Int], outcome: StrikeOutcome)?

        for mask in 1..<(1 << n) {
            if mask.nonzeroBitCount < 2 { continue }
            var idxs: [Int] = []
            var subset: [String] = []
            for i in 0..<n where (mask & (1 << i)) != 0 {
                idxs.append(i)
                subset.append(tray[i])
            }
            guard let hit = match(parts: subset) else { continue }
            let outcome = CombatMath.computeStrike(
                entry: hit,
                combo: max(1, combo + 1),
                foeShield: foeShield,
                shieldBroken: shieldBroken
            )
            if let cur = best {
                if outcome.damage > cur.outcome.damage ||
                    (outcome.damage == cur.outcome.damage && idxs.count > cur.indices.count) {
                    best = (hit, idxs, outcome)
                }
            } else {
                best = (hit, idxs, outcome)
            }
        }
        return best
    }

    /// Returns all radicals that can complete a character when combined with the current tray contents.
    public func wantedRadicals(in tray: [String], pool: RadicalPool, trayCapacity: Int) -> Set<String> {
        guard tray.count < trayCapacity else { return [] }
        let poolSet = Set(pool.components)
        let poolChars = characters.filter { $0.parts.allSatisfy { poolSet.contains($0) } }
        var wanted: Set<String> = []

        let n = tray.count
        for ch in poolChars {
            for mask in 0..<(1 << n) {
                let usedCount = mask.nonzeroBitCount
                guard ch.parts.count == usedCount + 1 else { continue }
                var remaining = ch.parts
                var ok = true
                for i in 0..<n where (mask & (1 << i)) != 0 {
                    if let pos = remaining.firstIndex(of: tray[i]) {
                        remaining.remove(at: pos)
                    } else {
                        ok = false
                        break
                    }
                }
                if ok, remaining.count == 1 {
                    wanted.insert(remaining[0])
                }
            }
        }
        return wanted
    }

    public func pools(forLevel level: Int) -> [RadicalPool] {
        let filtered = sets.filter { $0.level == level }
        return filtered.isEmpty ? sets : filtered
    }
}
