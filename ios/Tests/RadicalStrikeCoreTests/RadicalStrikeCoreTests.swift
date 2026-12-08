import XCTest
@testable import RadicalStrikeCore

final class RadicalStrikeCoreTests: XCTestCase {
    func testBundledLexiconLoadsCleanly() throws {
        let lex = try Lexicon.loadBundled()
        XCTAssertGreaterThan(lex.characters.count, 1000)
        XCTAssertGreaterThan(lex.components.count, 100)
        XCTAssertGreaterThan(lex.words.count, 1000)
        XCTAssertGreaterThan(lex.idioms.count, 400)
        XCTAssertEqual(lex.sets.count, 30)
    }

    func testRadicalMatchingOrderIndependent() throws {
        let lex = try Lexicon.loadBundled()
        let he1 = lex.match(parts: ["氵", "可"])
        let he2 = lex.match(parts: ["可", "氵"])
        XCTAssertEqual(he1?.char, "河")
        XCTAssertEqual(he1, he2)
        XCTAssertEqual(he1?.resolvedElement, .water)

        let ming = lex.match(parts: ["日", "月"])
        XCTAssertEqual(ming?.char, "明")

        // Expanded everyday chars & intermediate 3-part decompositions
        XCTAssertEqual(lex.match(parts: ["亻", "曾"])?.char, "僧")
        XCTAssertEqual(lex.match(parts: ["火", "页"])?.char, "烦")
        XCTAssertEqual(lex.match(parts: ["木", "不"])?.char, "杯")
        XCTAssertEqual(lex.match(parts: ["木", "木", "火"])?.char, "焚")
        XCTAssertEqual(lex.match(parts: ["氵", "火", "火"])?.char, "淡")
        XCTAssertEqual(lex.match(parts: ["讠", "火", "火"])?.char, "谈")
        XCTAssertEqual(lex.match(parts: ["口", "口", "口"])?.char, "品")

        // Variant-radical soft fallback (exact match still takes priority)
        XCTAssertEqual(lex.match(parts: ["人", "木"])?.char, "休")
        XCTAssertEqual(lex.match(parts: ["禾", "刀"])?.char, "利")
        XCTAssertEqual(lex.match(parts: ["口", "大"])?.char, "因")
        XCTAssertEqual(lex.match(parts: ["心", "白"])?.char, "怕")
        XCTAssertEqual(lex.match(parts: ["忄", "田"])?.char, "思")
        XCTAssertEqual(lex.match(parts: ["口", "木"])?.char, "呆") // Exact beats soft 困
        XCTAssertEqual(lex.match(parts: ["囗", "木"])?.char, "困")
    }

    func testTraditionalLexiconLoadsAndMatches() throws {
        let lex = try Lexicon.loadBundled(script: .traditional)
        XCTAssertGreaterThan(lex.uniqueCharacters.count, 1000)
        XCTAssertEqual(lex.match(parts: ["言", "兌"])?.char, "說")
        XCTAssertEqual(lex.match(parts: ["金", "肖"])?.char, "銷")
        XCTAssertEqual(lex.match(parts: ["日", "寺"])?.char, "時")
        XCTAssertEqual(lex.match(parts: ["辶", "言"])?.char, "這")
        XCTAssertEqual(lex.match(parts: ["辶", "隹"])?.char, "進")
        XCTAssertEqual(lex.match(parts: ["竹", "聿"])?.char, "筆")
        XCTAssertEqual(lex.match(parts: ["金", "童"])?.char, "鐘")
        XCTAssertEqual(lex.match(parts: ["車", "車", "車"])?.char, "轟")
        XCTAssertEqual(lex.match(parts: ["門", "月"])?.char, "閒")
        XCTAssertEqual(lex.match(parts: ["人", "木"])?.char, "休")
    }

    func testFiveElementCounterAndMetalShieldPierce() throws {
        let lex = try Lexicon.loadBundled()
        let he = try XCTUnwrap(lex.match(parts: ["氵", "可"]))
        let counter = CombatMath.computeStrike(entry: he, combo: 1, foeShield: .fire, shieldBroken: false)
        let neutral = CombatMath.computeStrike(entry: he, combo: 1, foeShield: .wood, shieldBroken: false)
        XCTAssertTrue(counter.isCounter)
        XCTAssertGreaterThan(counter.damage, neutral.damage)

        // Metal ignores earth/fire resistance
        let metalMul = CombatMath.elementMultiplier(element: .metal, foeShield: .fire, shieldBroken: false)
        XCTAssertEqual(metalMul.multiplier, 1.0)
        XCTAssertFalse(metalMul.isResisted)
    }

    func testSessionCastAndWoodHeal() throws {
        let lex = try Lexicon.loadBundled()
        let pool = try XCTUnwrap(lex.sets.first)
        var session = RadicalSession(level: ExamLevel.all[0], mode: .char, pool: pool)
        session.playerHP = 80
        session.foeShield = .fire

        XCTAssertTrue(session.catchRadical("氵"))
        XCTAssertTrue(session.catchRadical("可"))
        let res = session.cast(using: lex)
        guard case .forged(let entry, let outcome, _) = res else {
            return XCTFail("Expected forged character, got \(res)")
        }
        XCTAssertEqual(entry.char, "河")
        XCTAssertTrue(outcome.isCounter)
        XCTAssertEqual(session.tray.count, 0)
        XCTAssertLessThan(session.foeHP, session.foeMaxHP)

        // Misspell costs 8 HP and resets combo
        XCTAssertTrue(session.catchRadical("氵"))
        let bad = session.cast(using: lex)
        XCTAssertEqual(bad, .misspell(penalty: 8))
        XCTAssertEqual(session.combo, 0)
        XCTAssertEqual(session.playerHP, 72)
    }

    func testDailyChallengeDeterminism() {
        let idx1 = DailyChallenge.poolIndex(for: "2026-12-07", poolCount: 6)
        let idx2 = DailyChallenge.poolIndex(for: "2026-12-07", poolCount: 6)
        XCTAssertEqual(idx1, idx2)

        var rng1 = SeededRNG(seed: DailyChallenge.seed(for: "2026-12-07"))
        var rng2 = SeededRNG(seed: DailyChallenge.seed(for: "2026-12-07"))
        XCTAssertEqual(rng1.next(), rng2.next())
    }
}
