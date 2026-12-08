#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI
import RadicalStrikeCore

@main
struct RadicalStrikeApp: App {
    @StateObject private var store = PersistenceAndGameCenter()
    @AppStorage("jiezi.script") private var scriptRaw: String = ChineseScript.systemDefault.rawValue
    private let simplifiedLexicon: Lexicon
    private let traditionalLexicon: Lexicon

    init() {
        do {
            self.simplifiedLexicon = try Lexicon.loadBundled(script: .simplified, from: .main)
            self.traditionalLexicon = (try? Lexicon.loadBundled(script: .traditional, from: .main)) ?? self.simplifiedLexicon
        } catch {
            fatalError("Failed to load bundled lexicon.json: \(error)")
        }
    }

    private var activeScript: ChineseScript {
        ChineseScript(rawValue: scriptRaw) ?? .simplified
    }

    var body: some Scene {
        WindowGroup {
            ContentView(
                lexicon: activeScript == .traditional ? traditionalLexicon : simplifiedLexicon,
                script: Binding(
                    get: { activeScript },
                    set: {
                        scriptRaw = $0.rawValue
                        AudioEngine.shared.speechLanguage = $0.speechLanguage
                    }
                ),
                store: store
            )
            .onAppear {
                AudioEngine.shared.speechLanguage = activeScript.speechLanguage
                store.authenticateGameCenter()
                HapticsEngine.shared.prepare()
            }
        }
    }
}
#endif
