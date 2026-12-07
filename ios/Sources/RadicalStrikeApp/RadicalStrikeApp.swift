#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI
import RadicalStrikeCore

@main
struct RadicalStrikeApp: App {
    @StateObject private var store = PersistenceAndGameCenter()
    private let lexicon: Lexicon

    init() {
        do {
            self.lexicon = try Lexicon.loadBundled(from: .main)
        } catch {
            fatalError("Failed to load bundled lexicon.json: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(lexicon: lexicon, store: store)
                .onAppear {
                    store.authenticateGameCenter()
                    HapticsEngine.shared.prepare()
                }
        }
    }
}
#endif
