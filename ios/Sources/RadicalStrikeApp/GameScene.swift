#if canImport(SpriteKit) && canImport(UIKit)
import SpriteKit
import UIKit
import RadicalStrikeCore

/// Delegate bridging 120Hz SpriteKit game events back to the SwiftUI HUD.
protocol GameSceneBridge: AnyObject {
    func sceneDidUpdateSession(_ session: RadicalSession, preview: CharacterEntry?)
    func sceneDidFinish(_ session: RadicalSession)
}

/// 120Hz SpriteKit ink-wash canvas for 《接字斩妖 · Radical Strike》.
final class GameScene: SKScene {
    weak var bridge: GameSceneBridge?

    private let lexicon: Lexicon
    private(set) var session: RadicalSession
    private var rng: SeededRNG

    private var lastUpdateTime: TimeInterval = 0
    private var spawnTimer: TimeInterval = 0.65
    private var shaTimer: TimeInterval = 3.2
    private var shieldTimer: TimeInterval = 7.0
    private var hitstopTimer: TimeInterval = 0

    // Nodes
    private let demonNode = SKNode()
    private let demonAura = SKShapeNode(circleOfRadius: 46)
    private let demonLabel = SKLabelNode(fontNamed: "Kaiti SC")
    private let shieldBadge = SKLabelNode(fontNamed: "Songti SC")
    private let inkstoneNode = SKNode()
    private let inkstoneBody = SKShapeNode()

    private struct FallingTile {
        let node: SKNode
        let radical: String
        let isSha: Bool
        let element: RadicalElement
        var vx: CGFloat
        var vy: CGFloat
    }
    private var falling: [FallingTile] = []

    // Non-occluding relative horizontal touch drag
    private var activeTouch: UITouch?
    private var lastTouchX: CGFloat = 0
    private var touchMoved: Bool = false
    private var touchStartTime: TimeInterval = 0

    private let foeFaces = ["魑", "魅", "魍", "魎", "夔", "饕", "貔", "螭", "蜃", "魈"]
    private let shaGlyphs = ["厄", "煞", "噬", "魘", "祟", "殃", "凶", "咒"]

    init(size: CGSize, lexicon: Lexicon, session: RadicalSession) {
        self.lexicon = lexicon
        self.session = session
        let seed = session.isDaily
            ? DailyChallenge.seed(for: DailyChallenge.dateKey())
            : UInt32.random(in: 1...UInt32.max)
        self.rng = SeededRNG(seed: seed)
        super.init(size: size)
        self.scaleMode = .resizeFill
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        view.preferredFramesPerSecond = 120
        backgroundColor = UIColor { tc in
            tc.userInterfaceStyle == .dark
                ? UIColor(red: 0.149, green: 0.137, blue: 0.122, alpha: 1)
                : UIColor(red: 0.898, green: 0.855, blue: 0.769, alpha: 1)
        }
        setupDemon()
        setupInkstone()
        notifyBridge()
    }

    private func setupDemon() {
        demonNode.position = CGPoint(x: size.width / 2, y: size.height - 76)
        demonAura.fillColor = UIColor.black.withAlphaComponent(0.84)
        demonAura.lineWidth = 3.0
        demonAura.strokeColor = InkTheme.uiColor(for: .fire)
        demonNode.addChild(demonAura)

        demonLabel.text = foeFaces.randomElement(using: &rng) ?? "魑"
        demonLabel.fontSize = 38
        demonLabel.fontColor = UIColor(red: 0.94, green: 0.90, blue: 0.83, alpha: 1)
        demonLabel.verticalAlignmentMode = .center
        demonNode.addChild(demonLabel)

        shieldBadge.fontSize = 13
        shieldBadge.position = CGPoint(x: 0, y: -58)
        demonNode.addChild(shieldBadge)
        updateShieldVisual()

        let breathe = SKAction.sequence([
            SKAction.scale(to: 1.04, duration: 1.2),
            SKAction.scale(to: 0.97, duration: 1.2)
        ])
        demonAura.run(.repeatForever(breathe))
        addChild(demonNode)
    }

    private func setupInkstone() {
        let w: CGFloat = 108
        let h: CGFloat = 24
        let rect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
        inkstoneBody.path = UIBezierPath(roundedRect: rect, cornerRadius: 8).cgPath
        inkstoneBody.fillColor = UIColor(red: 0.12, green: 0.11, blue: 0.10, alpha: 0.94)
        inkstoneBody.strokeColor = UIColor(red: 0.72, green: 0.20, blue: 0.16, alpha: 0.75)
        inkstoneBody.lineWidth = 1.5
        inkstoneNode.addChild(inkstoneBody)
        inkstoneNode.position = CGPoint(x: size.width / 2, y: 84)
        addChild(inkstoneNode)
    }

    private func updateShieldVisual() {
        let el = RadicalElement(rawValue: session.foeShield.rawValue) ?? .fire
        demonAura.strokeColor = session.shieldBrokenRemaining > 0
            ? UIColor.systemGray
            : InkTheme.uiColor(for: el)
        shieldBadge.text = session.shieldBrokenRemaining > 0
            ? "护体已破"
            : "\(el.accessibleSymbol) \(session.foeShield.rawValue)护体"
        shieldBadge.fontColor = InkTheme.uiColor(for: el)
    }

    // MARK: - Public Controls (called from SwiftUI buttons)

    func triggerCast() {
        guard !session.isOver else { return }
        let result = session.cast(using: lexicon)
        switch result {
        case .emptyTray:
            break
        case .misspell(let penalty):
            AudioEngine.shared.playError()
            HapticsEngine.shared.playError()
            spawnFloatingText("讹字 -\(penalty)", at: CGPoint(x: inkstoneNode.position.x, y: 98), color: .systemRed)
            shakeScreen(amplitude: 7)
        case .forged(let entry, let outcome, let wordChain):
            AudioEngine.shared.playCast(combo: session.combo, element: entry.resolvedElement)
            AudioEngine.shared.speak(wordChain ?? entry.char)
            HapticsEngine.shared.playStrike(heavy: outcome.shouldHitstop)
            launchCalligraphyStrike(entry: entry, outcome: outcome, wordChain: wordChain)
            if outcome.shouldHitstop {
                hitstopTimer = 0.055
            }
            shakeScreen(amplitude: outcome.isCounter || outcome.isRareBonus ? 11 : 6)
        }
        updateShieldVisual()
        notifyBridge()
        if session.isOver {
            if session.didWin {
                AudioEngine.shared.playVictory()
                HapticsEngine.shared.playVictory()
            }
            bridge?.sceneDidFinish(session)
        }
    }

    func triggerWipe() {
        guard let removed = session.wipeLast() else { return }
        HapticsEngine.shared.playCatch(element: .neutral, isRare: false)
        spawnFloatingText("拂「\(removed)」", at: CGPoint(x: inkstoneNode.position.x, y: 96), color: .secondaryLabel)
        notifyBridge()
    }

    // MARK: - Touch Handling (Non-occluding relative drag + tap to cast)

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard activeTouch == nil, let t = touches.first, !session.isOver else { return }
        activeTouch = t
        lastTouchX = t.location(in: self).x
        touchMoved = false
        touchStartTime = t.timestamp
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = activeTouch, touches.contains(t), !session.isOver else { return }
        let x = t.location(in: self).x
        let dx = x - lastTouchX
        if abs(dx) > 4 { touchMoved = true }
        lastTouchX = x
        let halfW: CGFloat = 56
        inkstoneNode.position.x = min(max(halfW, inkstoneNode.position.x + dx), size.width - halfW)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = activeTouch, touches.contains(t) else { return }
        activeTouch = nil
        if !touchMoved && (t.timestamp - touchStartTime) < 0.28 {
            triggerCast()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        activeTouch = nil
    }

    // MARK: - 120Hz Frame Loop

    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 { lastUpdateTime = currentTime; return }
        let dt = min(0.05, currentTime - lastUpdateTime)
        lastUpdateTime = currentTime
        guard !session.isOver else { return }

        if hitstopTimer > 0 {
            hitstopTimer = max(0, hitstopTimer - dt)
            return
        }

        session.elapsed += dt
        if session.shieldBrokenRemaining > 0 {
            session.shieldBrokenRemaining = max(0, session.shieldBrokenRemaining - dt)
            if session.shieldBrokenRemaining == 0 { updateShieldVisual() }
        }

        shieldTimer -= dt
        if shieldTimer <= 0 {
            let others = FiveElement.allCases.filter { $0 != session.foeShield }
            session.foeShield = others.randomElement(using: &rng) ?? .water
            demonLabel.text = foeFaces.randomElement(using: &rng) ?? "魑"
            shieldTimer = 6.5
            updateShieldVisual()
        }

        spawnTimer -= dt
        if spawnTimer <= 0 {
            spawnRadical()
            spawnTimer = session.level.spawnInterval * Double.random(in: 0.78...1.25, using: &rng)
        }

        shaTimer -= dt
        if shaTimer <= 0 {
            spawnSha()
            shaTimer = (3.3 / session.level.shaRate) * Double.random(in: 0.75...1.3, using: &rng)
        }

        let catchY = inkstoneNode.position.y
        let halfCatch: CGFloat = 60

        for i in stride(from: falling.count - 1, through: 0, by: -1) {
            var item = falling[i]
            item.node.position.x += item.vx * CGFloat(dt)
            item.node.position.y -= item.vy * CGFloat(dt)

            if item.node.position.x < 24 || item.node.position.x > size.width - 24 {
                item.vx = -item.vx
                item.node.position.x = min(max(24, item.node.position.x), size.width - 24)
            }
            falling[i] = item

            // Catch collision
            if abs(item.node.position.y - catchY) < 22 && abs(item.node.position.x - inkstoneNode.position.x) < halfCatch {
                item.node.removeFromParent()
                falling.remove(at: i)
                if item.isSha {
                    session.hitBySha()
                    AudioEngine.shared.playError()
                    HapticsEngine.shared.playError()
                    spawnInkBurst(at: inkstoneNode.position, color: .systemRed, count: 14)
                    spawnFloatingText("中煞 -12", at: CGPoint(x: inkstoneNode.position.x, y: catchY + 34), color: .systemRed)
                    shakeScreen(amplitude: 9)
                } else if session.catchRadical(item.radical) {
                    let isRare = (lexicon.components[item.radical]?.strokes ?? 3) >= 7
                    AudioEngine.shared.playCatch(isRare: isRare)
                    HapticsEngine.shared.playCatch(element: item.element, isRare: isRare)
                    spawnInkBurst(at: inkstoneNode.position, color: InkTheme.uiColor(for: item.element), count: 8)
                }
                notifyBridge()
                if session.isOver { bridge?.sceneDidFinish(session) }
                continue
            }

            // Missed off bottom
            if item.node.position.y < -28 {
                item.node.removeFromParent()
                falling.remove(at: i)
                if !item.isSha {
                    session.recordMiss()
                    notifyBridge()
                    if session.isOver { bridge?.sceneDidFinish(session) }
                }
            }
        }
    }

    private func spawnRadical() {
        let wanted = lexicon.wantedRadicals(in: session.tray, pool: session.pool, trayCapacity: session.trayCapacity)
        let radical: String
        if !wanted.isEmpty && Double.random(in: 0...1, using: &rng) < 0.62 {
            radical = Array(wanted).sorted().randomElement(using: &rng) ?? session.pool.components[0]
        } else {
            radical = session.pool.components.randomElement(using: &rng) ?? "木"
        }

        let info = lexicon.components[radical]
        let el = RadicalElement(rawValue: info?.element ?? "无") ?? .neutral
        let container = SKNode()
        let bg = SKShapeNode(rectOf: CGSize(width: 42, height: 42), cornerRadius: 6)
        bg.fillColor = UIColor { tc in
            tc.userInterfaceStyle == .dark
                ? UIColor(red: 0.12, green: 0.11, blue: 0.10, alpha: 0.96)
                : UIColor(red: 0.95, green: 0.92, blue: 0.85, alpha: 0.96)
        }
        let highlight = session.level.showHintGlow && wanted.contains(radical)
        bg.strokeColor = highlight ? UIColor(red: 0.24, green: 0.42, blue: 0.31, alpha: 1) : InkTheme.uiColor(for: el)
        bg.lineWidth = highlight ? 2.4 : 1.3
        container.addChild(bg)

        let lbl = SKLabelNode(fontNamed: "Songti SC")
        lbl.text = radical
        lbl.fontSize = 24
        lbl.fontColor = InkTheme.uiColor(for: el)
        lbl.verticalAlignmentMode = .center
        container.addChild(lbl)

        let startX = CGFloat.random(in: 36...(max(40, size.width - 36)), using: &rng)
        container.position = CGPoint(x: startX, y: size.height - 120)
        addChild(container)

        let speed = CGFloat(115.0 * session.level.fallSpeed) * CGFloat.random(in: 0.85...1.2, using: &rng)
        let drift = CGFloat.random(in: -22...22, using: &rng)
        falling.append(FallingTile(node: container, radical: radical, isSha: false, element: el, vx: drift, vy: speed))
    }

    private func spawnSha() {
        let glyph = shaGlyphs.randomElement(using: &rng) ?? "煞"
        let container = SKNode()
        let orb = SKShapeNode(circleOfRadius: 20)
        orb.fillColor = UIColor.black.withAlphaComponent(0.92)
        orb.strokeColor = UIColor(red: 0.72, green: 0.20, blue: 0.16, alpha: 1)
        orb.lineWidth = 2.0
        container.addChild(orb)

        let lbl = SKLabelNode(fontNamed: "Kaiti SC")
        lbl.text = glyph
        lbl.fontSize = 20
        lbl.fontColor = UIColor(red: 0.92, green: 0.40, blue: 0.32, alpha: 1)
        lbl.verticalAlignmentMode = .center
        container.addChild(lbl)

        let startX = CGFloat.random(in: 36...(max(40, size.width - 36)), using: &rng)
        container.position = CGPoint(x: startX, y: size.height - 120)
        addChild(container)

        let speed = CGFloat(145.0 * session.level.fallSpeed)
        falling.append(FallingTile(node: container, radical: glyph, isSha: true, element: .neutral, vx: 0, vy: speed))
    }

    private func launchCalligraphyStrike(entry: CharacterEntry, outcome: StrikeOutcome, wordChain: String?) {
        let weapon = SKLabelNode(fontNamed: "Kaiti SC")
        weapon.text = wordChain ?? entry.char
        weapon.fontSize = outcome.isHeavyThreePart || outcome.isRareBonus ? 48 : 38
        weapon.fontColor = outcome.isCounter ? UIColor(red: 0.72, green: 0.20, blue: 0.16, alpha: 1) : InkTheme.uiColor(for: entry.resolvedElement)
        weapon.position = CGPoint(x: inkstoneNode.position.x, y: inkstoneNode.position.y + 44)
        addChild(weapon)

        let target = demonNode.position
        let fly = SKAction.move(to: target, duration: 0.28)
        fly.timingMode = .easeIn
        weapon.run(.sequence([
            .scale(to: 1.25, duration: 0.08),
            fly,
            .run { [weak self] in
                guard let self else { return }
                let col = outcome.isCounter ? UIColor(red: 0.72, green: 0.20, blue: 0.16, alpha: 1) : InkTheme.uiColor(for: entry.resolvedElement)
                self.spawnInkBurst(at: target, color: col, count: outcome.shouldHitstop ? 22 : 12)
                let tag = (outcome.isCounter ? "相克 " : "") + (outcome.isRareBonus ? "生僻 " : "") + "-\(outcome.damage)"
                self.spawnFloatingText(tag, at: CGPoint(x: target.x, y: target.y - 44), color: col)
            },
            .removeFromParent()
        ]))
    }

    private func spawnInkBurst(at point: CGPoint, color: UIColor, count: Int) {
        for _ in 0..<count {
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 2.0...4.8))
            dot.fillColor = color
            dot.strokeColor = .clear
            dot.position = point
            addChild(dot)
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: 24...86)
            let dest = CGPoint(x: point.x + cos(angle) * dist, y: point.y + sin(angle) * dist)
            dot.run(.sequence([
                .group([.move(to: dest, duration: 0.38), .fadeOut(withDuration: 0.38)]),
                .removeFromParent()
            ]))
        }
    }

    private func spawnFloatingText(_ text: String, at point: CGPoint, color: UIColor) {
        let lbl = SKLabelNode(fontNamed: "Songti SC")
        lbl.text = text
        lbl.fontSize = 15
        lbl.fontColor = color
        lbl.position = point
        addChild(lbl)
        lbl.run(.sequence([
            .group([.moveBy(x: 0, y: 36, duration: 0.75), .fadeOut(withDuration: 0.75)]),
            .removeFromParent()
        ]))
    }

    private func shakeScreen(amplitude: CGFloat) {
        let move1 = SKAction.moveBy(x: amplitude, y: 0, duration: 0.03)
        let move2 = SKAction.moveBy(x: -amplitude * 2, y: 0, duration: 0.05)
        let move3 = SKAction.moveBy(x: amplitude, y: 0, duration: 0.03)
        demonNode.run(.sequence([move1, move2, move3]))
    }

    private func notifyBridge() {
        let preview = lexicon.bestPick(
            in: session.tray,
            foeShield: session.foeShield,
            shieldBroken: session.shieldBrokenRemaining > 0,
            combo: session.combo
        )?.entry
        bridge?.sceneDidUpdateSession(session, preview: preview)
    }
}
#endif
