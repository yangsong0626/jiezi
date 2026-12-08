#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI
import RadicalStrikeCore

struct ActiveRun: Identifiable {
    let id = UUID()
    let level: ExamLevel
    let mode: GameMode
    let isDaily: Bool
}

struct ContentView: View {
    let lexicon: Lexicon
    @Binding var script: ChineseScript
    @ObservedObject var store: PersistenceAndGameCenter

    @State private var selectedMode: GameMode = .char
    @State private var activeRun: ActiveRun? = nil
    @State private var soundOn: Bool = true
    @State private var speechOn: Bool = true
    @State private var hapticsOn: Bool = true

    private var isHant: Bool { script == .traditional }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    headerView
                    dailyChallengeCard
                    modePicker
                    examLevelList
                    codexAndToggles
                }
                .padding(20)
            }
            .background(InkTheme.paper.ignoresSafeArea())
            .fullScreenCover(item: $activeRun) { run in
                GamePlayView(
                    lexicon: lexicon,
                    level: run.level,
                    mode: run.mode,
                    isDaily: run.isDaily,
                    store: store,
                    onExit: { activeRun = nil }
                )
            }
        }
    }

    private var headerView: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("接字")
                    .font(InkTheme.calligraphyFont(size: 44))
                    .foregroundStyle(InkTheme.ink)
                Text(isHant ? "斬妖" : "斩妖")
                    .font(InkTheme.calligraphyFont(size: 44))
                    .foregroundStyle(InkTheme.vermilion)
            }
            Text(isHant ? "RADICAL STRIKE · 100% 離線文房漢字動作遊戲" : "RADICAL STRIKE · 100% 离线文房汉字动作游戏")
                .font(.caption)
                .tracking(1.2)
                .foregroundStyle(InkTheme.inkMuted)
        }
        .padding(.top, 8)
    }

    private var dailyChallengeCard: some View {
        let today = DailyChallenge.dateKey()
        let cleared = store.save.dailyLastDate == today
        return Button {
            activeRun = ActiveRun(level: ExamLevel.all[2], mode: .char, isDaily: true)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isHant ? "今日文試 · Daily Trial" : "今日文试 · Daily Trial")
                        .font(InkTheme.calligraphyFont(size: 22))
                        .foregroundStyle(InkTheme.vermilion)
                    Text("\(today) · \(isHant ? "全球同題鄉試" : "全球同题乡试")\(store.save.dailyStreak > 0 ? " · \(isHant ? "連破" : "连破") \(store.save.dailyStreak) 日" : "")")
                        .font(.caption)
                        .foregroundStyle(InkTheme.inkMuted)
                }
                Spacer()
                Text(cleared ? "已破 ✓" : (isHant ? "開考" : "开考"))
                    .font(InkTheme.serifFont(size: 13, weight: .bold))
                    .foregroundStyle(InkTheme.paper)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(cleared ? InkTheme.jade : InkTheme.vermilion)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .padding(14)
            .background(InkTheme.vermilion.opacity(0.08))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(InkTheme.vermilion, lineWidth: 1.5))
        }
    }

    private var modePicker: some View {
        Picker("模式", selection: $selectedMode) {
            ForEach(GameMode.allCases, id: \.self) { m in
                Text("\(m.titleZH) · \(m.titleEN)").tag(m)
            }
        }
        .pickerStyle(.segmented)
    }

    private var examLevelList: some View {
        VStack(spacing: 8) {
            ForEach(ExamLevel.all) { lv in
                Button {
                    activeRun = ActiveRun(level: lv, mode: selectedMode, isDaily: false)
                } label: {
                    HStack(spacing: 12) {
                        Text(lv.nameZH)
                            .font(InkTheme.calligraphyFont(size: 24))
                            .foregroundStyle(InkTheme.vermilion)
                            .frame(width: 54, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(lv.nameEN)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(InkTheme.ink)
                                if let best = store.save.bestTimeByLevel[lv.id] {
                                    Text("最快 \(Int(best))s")
                                        .font(.caption2)
                                        .foregroundStyle(InkTheme.jade)
                                }
                            }
                            Text(lv.subtitleZH)
                                .font(.caption)
                                .foregroundStyle(InkTheme.inkMuted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(InkTheme.inkMuted)
                    }
                    .padding(12)
                    .background(InkTheme.paperSecondary)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(InkTheme.rule, lineWidth: 1))
                }
            }
        }
    }

    private var codexAndToggles: some View {
        VStack(spacing: 12) {
            NavigationLink {
                CodexView(lexicon: lexicon, save: store.save)
            } label: {
                HStack {
                    Image(systemName: "book.closed.fill").foregroundStyle(InkTheme.vermilion)
                    Text("朱砂字卷 · 已收 \(store.save.seenCounts.count) / \(lexicon.uniqueCharacters.count) 字")
                        .font(InkTheme.serifFont(size: 14, weight: .semibold))
                        .foregroundStyle(InkTheme.ink)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(InkTheme.inkMuted)
                }
                .padding(12)
                .background(InkTheme.paperSecondary)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(InkTheme.rule, lineWidth: 1))
            }

            HStack(spacing: 10) {
                Button {
                    script = isHant ? .simplified : .traditional
                } label: {
                    Text(isHant ? "繁體" : "简体")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(InkTheme.vermilion)
                        .foregroundStyle(InkTheme.paper)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                toggleChip("音效", isOn: $soundOn) { AudioEngine.shared.soundEnabled = soundOn }
                toggleChip("念字", isOn: $speechOn) { AudioEngine.shared.speechEnabled = speechOn }
                toggleChip(isHant ? "觸感" : "触感", isOn: $hapticsOn) { HapticsEngine.shared.isEnabled = hapticsOn }
            }
        }
    }

    private func toggleChip(_ title: String, isOn: Binding<Bool>, onChange: @escaping () -> Void) -> some View {
        Button {
            isOn.wrappedValue.toggle()
            onChange()
        } label: {
            Text("\(title) \(isOn.wrappedValue ? (isHant ? "開" : "开") : (isHant ? "關" : "关"))")
                .font(.caption)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isOn.wrappedValue ? InkTheme.ink : InkTheme.paperSecondary)
                .foregroundStyle(isOn.wrappedValue ? InkTheme.paper : InkTheme.inkMuted)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }
}
#endif
