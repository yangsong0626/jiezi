#if canImport(SwiftUI) && canImport(SpriteKit) && canImport(UIKit)
import SwiftUI
import SpriteKit
import RadicalStrikeCore

@MainActor
final class GamePlayModel: ObservableObject, GameSceneBridge {
    @Published var session: RadicalSession
    @Published var preview: CharacterEntry?
    @Published var newlyCollected: Int = 0
    @Published var showResult: Bool = false

    let lexicon: Lexicon
    let scene: GameScene
    private let store: PersistenceAndGameCenter

    init(lexicon: Lexicon, level: ExamLevel, mode: GameMode, isDaily: Bool, store: PersistenceAndGameCenter) {
        self.lexicon = lexicon
        self.store = store
        let pools = lexicon.pools(forLevel: level.id)
        let chosenPool: RadicalPool
        if isDaily {
            let idx = DailyChallenge.poolIndex(for: DailyChallenge.dateKey(), poolCount: pools.count)
            chosenPool = pools[idx]
        } else {
            chosenPool = pools.randomElement() ?? lexicon.sets[0]
        }
        let initial = RadicalSession(level: level, mode: mode, pool: chosenPool, isDaily: isDaily)
        self.session = initial
        self.scene = GameScene(size: CGSize(width: 390, height: 580), lexicon: lexicon, session: initial)
        self.scene.bridge = self
    }

    nonisolated func sceneDidUpdateSession(_ session: RadicalSession, preview: CharacterEntry?) {
        Task { @MainActor in
            self.session = session
            self.preview = preview
        }
    }

    nonisolated func sceneDidFinish(_ session: RadicalSession) {
        Task { @MainActor in
            self.session = session
            self.newlyCollected = self.store.recordRun(
                forged: session.forged,
                levelID: session.level.id,
                won: session.didWin,
                duration: session.elapsed,
                isDaily: session.isDaily
            )
            self.showResult = true
        }
    }
}

struct GamePlayView: View {
    @StateObject private var model: GamePlayModel
    @ObservedObject var store: PersistenceAndGameCenter
    let onExit: () -> Void

    init(lexicon: Lexicon, level: ExamLevel, mode: GameMode, isDaily: Bool, store: PersistenceAndGameCenter, onExit: @escaping () -> Void) {
        self.store = store
        self.onExit = onExit
        _model = StateObject(wrappedValue: GamePlayModel(
            lexicon: lexicon, level: level, mode: mode, isDaily: isDaily, store: store
        ))
    }

    var body: some View {
        ZStack {
            InkTheme.paper.ignoresSafeArea()
            VStack(spacing: 10) {
                topBar
                hpBars
                trayStrip
                SpriteView(scene: model.scene, preferredFramesPerSecond: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(InkTheme.rule, lineWidth: 1))
                actionPads
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .sheet(isPresented: $model.showResult) {
            resultSheet
                .presentationDetents([.medium, .large])
        }
    }

    private var topBar: some View {
        HStack {
            Button(action: onExit) {
                Label("返回", systemImage: "chevron.left")
                    .font(InkTheme.serifFont(size: 14))
                    .foregroundStyle(InkTheme.inkMuted)
            }
            Spacer()
            Text((model.session.isDaily ? "今日文试 · " : "") + model.session.level.nameZH)
                .font(InkTheme.calligraphyFont(size: 20))
                .foregroundStyle(InkTheme.ink)
            Spacer()
            Text("连击 \(model.session.combo)")
                .font(InkTheme.serifFont(size: 13, weight: .semibold))
                .foregroundStyle(model.session.combo > 1 ? InkTheme.vermilion : InkTheme.inkMuted)
        }
    }

    private var hpBars: some View {
        VStack(spacing: 6) {
            barRow(label: "字妖", current: model.session.foeHP, maxVal: model.session.foeMaxHP, tint: InkTheme.ink)
            barRow(label: "我", current: model.session.playerHP, maxVal: model.session.playerMaxHP, tint: InkTheme.vermilion)
        }
    }

    private func barRow(label: String, current: Int, maxVal: Int, tint: Color) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(InkTheme.serifFont(size: 12))
                .foregroundStyle(InkTheme.inkMuted)
                .frame(width: 28, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3).fill(InkTheme.paperSecondary)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(tint)
                        .frame(width: geo.size.width * CGFloat(max(0, current)) / CGFloat(max(1, maxVal)))
                        .animation(.easeOut(duration: 0.18), value: current)
                }
            }
            .frame(height: 9)
            Text("\(current)/\(maxVal)")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(InkTheme.inkMuted)
                .frame(width: 62, alignment: .trailing)
        }
    }

    private var trayStrip: some View {
        HStack(spacing: 8) {
            Text("砚中")
                .font(InkTheme.serifFont(size: 12, weight: .semibold))
                .foregroundStyle(InkTheme.inkMuted)
            ForEach(0..<model.session.trayCapacity, id: \.self) { idx in
                let ch = idx < model.session.tray.count ? model.session.tray[idx] : nil
                Text(ch ?? "空")
                    .font(InkTheme.serifFont(size: ch == nil ? 11 : 18, weight: .semibold))
                    .foregroundStyle(ch == nil ? InkTheme.inkMuted.opacity(0.35) : InkTheme.ink)
                    .frame(width: 30, height: 30)
                    .background(InkTheme.paperSecondary)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(InkTheme.rule, lineWidth: 1))
            }
            Spacer()
            if let pv = model.preview {
                if model.session.level.showPreviewChar {
                    HStack(spacing: 4) {
                        Text(pv.char)
                            .font(InkTheme.serifFont(size: 22, weight: .black))
                            .foregroundStyle(InkTheme.jade)
                        Text(pv.pinyin)
                            .font(.caption2)
                            .italic()
                            .foregroundStyle(InkTheme.inkMuted)
                    }
                } else {
                    Text("可成字")
                        .font(InkTheme.serifFont(size: 14, weight: .bold))
                        .foregroundStyle(InkTheme.jade)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var actionPads: some View {
        let canCast = model.preview != nil
        let castLabel: String = {
            guard let pv = model.preview else { return "落　笔" }
            return model.session.level.showPreviewChar ? "落笔 · \(pv.char)" : "落笔 · 成字"
        }()
        return HStack(spacing: 12) {
            Button(action: { model.scene.triggerCast() }) {
                Text(castLabel)
                    .font(InkTheme.serifFont(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(canCast ? InkTheme.jade : InkTheme.ink)
                    .foregroundStyle(InkTheme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            Button(action: { model.scene.triggerWipe() }) {
                Text("拂　去")
                    .font(InkTheme.serifFont(size: 17))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(InkTheme.paperSecondary)
                    .foregroundStyle(InkTheme.ink)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(InkTheme.ink, lineWidth: 1))
            }
        }
    }

    private var resultSheet: some View {
        let rareChars = Array(Set(model.session.forged.filter { $0.tier == 3 }.map(\.char)))
        let shareText = DailyChallenge.formatShareCard(
            dateKey: DailyChallenge.dateKey(),
            won: model.session.didWin,
            forgedCount: model.session.forged.count,
            rareChars: rareChars,
            bestCombo: model.session.bestCombo,
            durationSeconds: Int(model.session.elapsed.rounded()),
            streak: store.save.dailyStreak,
            codexCollected: store.save.seenCounts.count,
            codexTotal: model.lexicon.uniqueCharacters.count
        )
        return VStack(spacing: 16) {
            Text(model.session.didWin ? "字妖散了" : "墨尽人亡")
                .font(InkTheme.calligraphyFont(size: 36))
                .foregroundStyle(model.session.didWin ? InkTheme.jade : InkTheme.vermilion)

            HStack(spacing: 18) {
                stat("成字", "\(model.session.forged.count)")
                stat("生僻", "\(rareChars.count)")
                stat("最高连击", "\(model.session.bestCombo)")
                stat("用时", "\(Int(model.session.elapsed))s")
            }

            if model.newlyCollected > 0 {
                Text("朱砂字卷新收 \(model.newlyCollected) 字 · 共 \(store.save.seenCounts.count)/\(model.lexicon.characters.count)")
                    .font(InkTheme.serifFont(size: 13))
                    .foregroundStyle(InkTheme.gold)
            }

            HStack(spacing: 12) {
                ShareLink(item: shareText) {
                    Label("分享战报", systemImage: "square.and.arrow.up")
                        .font(InkTheme.serifFont(size: 15))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(InkTheme.paperSecondary)
                        .foregroundStyle(InkTheme.ink)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                Button(action: onExit) {
                    Text("返回书斋")
                        .font(InkTheme.serifFont(size: 15, weight: .semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(InkTheme.ink)
                        .foregroundStyle(InkTheme.paper)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(InkTheme.paper)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(InkTheme.serifFont(size: 20, weight: .bold)).foregroundStyle(InkTheme.ink)
            Text(label).font(.caption).foregroundStyle(InkTheme.inkMuted)
        }
    }
}
#endif
