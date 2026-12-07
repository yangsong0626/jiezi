#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI
import UIKit
import RadicalStrikeCore

/// Adaptive Xuan-paper (light) and Dark Ink / 乌金笺 (dark) design tokens.
enum InkTheme {
    static let paper = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.102, green: 0.094, blue: 0.082, alpha: 1) // #1A1815
            : UIColor(red: 0.937, green: 0.902, blue: 0.831, alpha: 1) // #EFE6D4
    })

    static let paperSecondary = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.149, green: 0.137, blue: 0.122, alpha: 1) // #26231F
            : UIColor(red: 0.898, green: 0.855, blue: 0.769, alpha: 1) // #E5DAC4
    })

    static let ink = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.937, green: 0.902, blue: 0.831, alpha: 1)
            : UIColor(red: 0.110, green: 0.102, blue: 0.090, alpha: 1) // #1C1A17
    })

    static let inkMuted = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.749, green: 0.706, blue: 0.635, alpha: 1)
            : UIColor(red: 0.310, green: 0.282, blue: 0.251, alpha: 1)
    })

    static let rule = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.239, green: 0.220, blue: 0.192, alpha: 1)
            : UIColor(red: 0.804, green: 0.749, blue: 0.624, alpha: 1)
    })

    static let vermilion = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.878, green: 0.388, blue: 0.310, alpha: 1)
            : UIColor(red: 0.722, green: 0.196, blue: 0.165, alpha: 1) // #B8322A
    })

    static let gold = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.812, green: 0.663, blue: 0.369, alpha: 1)
            : UIColor(red: 0.541, green: 0.427, blue: 0.184, alpha: 1)
    })

    static let jade = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 0.435, green: 0.663, blue: 0.514, alpha: 1)
            : UIColor(red: 0.239, green: 0.420, blue: 0.310, alpha: 1)
    })

    static func color(for element: RadicalElement) -> Color {
        Color(uiColor(for: element))
    }

    static func uiColor(for element: RadicalElement) -> UIColor {
        switch element.fiveElement {
        case .water: return UIColor(red: 0.122, green: 0.310, blue: 0.451, alpha: 1)
        case .fire:  return UIColor(red: 0.761, green: 0.353, blue: 0.173, alpha: 1)
        case .wood:  return UIColor(red: 0.184, green: 0.420, blue: 0.271, alpha: 1)
        case .metal: return UIColor(red: 0.541, green: 0.427, blue: 0.184, alpha: 1)
        case .earth: return UIColor(red: 0.420, green: 0.322, blue: 0.220, alpha: 1)
        case nil:    return UIColor(red: 0.310, green: 0.282, blue: 0.251, alpha: 1)
        }
    }

    static func calligraphyFont(size: CGFloat) -> Font {
        Font.custom("Kaiti SC", size: size, relativeTo: .title)
    }

    static func serifFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}
#endif
