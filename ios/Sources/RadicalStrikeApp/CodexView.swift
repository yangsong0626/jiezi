#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI
import RadicalStrikeCore

/// 《朱砂字卷》 — Interactive vermilion-seal dictionary of discovered characters.
struct CodexView: View {
    let lexicon: Lexicon
    let save: PlayerSave
    @State private var selectedElement: RadicalElement? = nil
    @State private var inspected: CharacterEntry? = nil

    private var filtered: [CharacterEntry] {
        let list = selectedElement == nil
            ? lexicon.uniqueCharacters
            : lexicon.uniqueCharacters.filter { $0.resolvedElement == selectedElement }
        return list.sorted { ($0.tier, $0.strokes) < ($1.tier, $1.strokes) }
    }

    var body: some View {
        VStack(spacing: 12) {
            if let entry = inspected {
                sealDetailCard(entry)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    filterPill(title: "全部", active: selectedElement == nil) { selectedElement = nil }
                    ForEach(RadicalElement.allCases, id: \.self) { el in
                        filterPill(title: "\(el.accessibleSymbol) \(el.rawValue)", active: selectedElement == el) {
                            selectedElement = el
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 8)], spacing: 10) {
                    ForEach(filtered) { entry in
                        let unlocked = (save.seenCounts[entry.char] ?? 0) > 0
                        VStack(spacing: 2) {
                            Text(unlocked ? entry.char : "〇")
                                .font(InkTheme.serifFont(size: 24, weight: .black))
                                .foregroundStyle(unlocked ? (entry.tier == 3 ? InkTheme.gold : InkTheme.ink) : InkTheme.inkMuted.opacity(0.35))
                            Text(unlocked ? entry.pinyin : entry.parts.joined())
                                .font(.system(size: 9))
                                .foregroundStyle(InkTheme.inkMuted)
                                .lineLimit(1)
                        }
                        .frame(width: 48, height: 50)
                        .background(inspected?.char == entry.char ? InkTheme.vermilion.opacity(0.14) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .onTapGesture {
                            guard unlocked else { return }
                            withAnimation(.easeOut(duration: 0.16)) { inspected = entry }
                            AudioEngine.shared.speak(entry.char)
                            HapticsEngine.shared.playCatch(element: entry.resolvedElement, isRare: entry.tier == 3)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .background(InkTheme.paper.ignoresSafeArea())
        .navigationTitle("朱砂字卷 (\(save.seenCounts.count)/\(lexicon.uniqueCharacters.count))")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sealDetailCard(_ entry: CharacterEntry) -> some View {
        HStack(spacing: 14) {
            Text(entry.char)
                .font(InkTheme.calligraphyFont(size: 36))
                .foregroundStyle(InkTheme.paper)
                .frame(width: 56, height: 56)
                .background(InkTheme.vermilion)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 3) {
                Text("\(entry.char)  \(entry.pinyin)  ·  \(entry.strokes) 画\(entry.tier == 3 ? " · 生僻 1.7×" : "")")
                    .font(InkTheme.serifFont(size: 14, weight: .bold))
                    .foregroundStyle(InkTheme.ink)
                Text("拆字：\(entry.parts.joined(separator: " + "))  ·  \(entry.resolvedElement.skillNameZH) (\(entry.resolvedElement.skillNameEN))")
                    .font(InkTheme.serifFont(size: 12))
                    .foregroundStyle(InkTheme.inkMuted)
                Text("已成字 \(save.seenCounts[entry.char] ?? 0) 次")
                    .font(.caption2)
                    .foregroundStyle(InkTheme.inkMuted)
            }
            Spacer()
            Button(action: { AudioEngine.shared.speak(entry.char) }) {
                Image(systemName: "speaker.wave.2.fill")
                    .foregroundStyle(InkTheme.vermilion)
            }
        }
        .padding(12)
        .background(InkTheme.paperSecondary)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(InkTheme.vermilion, lineWidth: 1))
        .padding(.horizontal, 16)
    }

    private func filterPill(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(InkTheme.serifFont(size: 12))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(active ? InkTheme.ink : InkTheme.paperSecondary)
                .foregroundStyle(active ? InkTheme.paper : InkTheme.inkMuted)
                .clipShape(Capsule())
        }
    }
}
#endif
