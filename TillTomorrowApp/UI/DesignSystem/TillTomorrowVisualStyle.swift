import AppKit
import SwiftUI

enum TillTomorrowSpacing {
    static let xSmall: CGFloat = 4
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let panelInset: CGFloat = 20
    static let xLarge: CGFloat = 24
}

enum TillTomorrowTone: Equatable {
    case ready
    case attention
    case rest
    case critical
    case neutral

    var color: Color {
        switch self {
        case .ready:
            Color(nsColor: .systemTeal)
        case .attention:
            Color(nsColor: .systemOrange)
        case .rest:
            Color.accentColor
        case .critical:
            Color(nsColor: .systemRed)
        case .neutral:
            Color.secondary
        }
    }

    /// Foreground for glyphs and text drawn on a tinted fill of the same
    /// tone. Dark appearance lightens the tone so it keeps at least 3:1
    /// non-text contrast against its own translucent background.
    func legibleColor(in colorScheme: ColorScheme) -> Color {
        guard colorScheme == .dark, self != .neutral else {
            return color
        }
        return color.mix(with: .white, by: 0.4)
    }
}

enum TillTomorrowMetrics {
    static let cardCornerRadius: CGFloat = 12
    static let compactCornerRadius: CGFloat = 8
    static let iconTileSize: CGFloat = 36
    static let contentMaxWidth: CGFloat = 820
    static let scheduleFormMaxWidth: CGFloat = 760
}

enum TillTomorrowSurface {
    /// Card fill that matches native grouped-form sections in light and dark
    /// appearance without translucency, so Reduce Transparency needs no
    /// separate treatment.
    static let cardFill = Color(nsColor: .quinarySystemFill)

    static func cardBorder(increasedContrast: Bool) -> Color {
        Color.primary.opacity(increasedContrast ? 0.28 : 0.07)
    }
}
