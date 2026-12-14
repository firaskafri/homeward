import AppKit
import TillTomorrowCore
import SwiftUI
import UniformTypeIdentifiers

struct TillTomorrowCard<Content: View>: View {
    private let padding: CGFloat
    private let content: Content

    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    init(
        padding: CGFloat = TillTomorrowSpacing.large,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(
                    cornerRadius: TillTomorrowMetrics.cardCornerRadius,
                    style: .continuous
                )
                .fill(TillTomorrowSurface.cardFill)
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: TillTomorrowMetrics.cardCornerRadius,
                    style: .continuous
                )
                .strokeBorder(
                    TillTomorrowSurface.cardBorder(
                        increasedContrast: colorSchemeContrast == .increased
                    )
                )
            }
    }
}

/// Applies the prominent style only while a primary action is enabled, so a
/// disabled default button never reads as available in dark appearance.
struct TillTomorrowPrimaryButtonStyle: ViewModifier {
    let isEnabled: Bool

    func body(content: Content) -> some View {
        // Enabled: the accent-filled default button. Disabled: the standard
        // bordered button, whose system disabled rendering keeps the label
        // legible in both appearances (a dimmed prominent fill does not).
        if isEnabled {
            content.buttonStyle(.borderedProminent)
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

extension View {
    func tillTomorrowPrimaryButton(isEnabled: Bool) -> some View {
        modifier(TillTomorrowPrimaryButtonStyle(isEnabled: isEnabled))
    }

    /// Fades the last few points of a scroll view so content continuing
    /// beneath a fixed action bar reads as scrollable rather than clipped.
    func tillTomorrowBottomScrollFade(height: CGFloat = TillTomorrowSpacing.xLarge) -> some View {
        mask {
            VStack(spacing: 0) {
                Rectangle()
                LinearGradient(
                    colors: [.black, .black.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: height)
            }
        }
    }
}

/// Section header used above cards in scrolling destinations so every page
/// shares one typographic rhythm with native grouped forms.
struct TillTomorrowSectionHeader: View {
    let title: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Page introduction shown at the top of each destination: one short,
/// secondary sentence beneath the native window title.
struct TillTomorrowPageIntroduction: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Centered empty or unavailable state with a primary-color title, matching
/// the proportions of empty states in Apple's own apps.
struct TillTomorrowEmptyState<Actions: View>: View {
    let title: String
    let systemImage: String
    let message: String
    let actions: Actions

    init(
        _ title: String,
        systemImage: String,
        message: String,
        @ViewBuilder actions: () -> Actions = { EmptyView() }
    ) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
        self.actions = actions()
    }

    var body: some View {
        VStack(spacing: TillTomorrowSpacing.medium) {
            Image(systemName: systemImage)
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            VStack(spacing: TillTomorrowSpacing.xSmall) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 360)
            actions
                .padding(.top, TillTomorrowSpacing.xSmall)
        }
        .padding(TillTomorrowSpacing.xLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
    }
}

/// Rounded tinted tile behind an SF Symbol, used for page, panel, and row
/// identity glyphs.
struct TillTomorrowIconTile: View {
    let systemImage: String
    let tone: TillTomorrowTone
    var size: CGFloat = TillTomorrowMetrics.iconTileSize

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(tone.legibleColor(in: colorScheme))
            .frame(width: size, height: size)
            .background(
                tone.color.opacity(0.14),
                in: RoundedRectangle(
                    cornerRadius: size * 0.26,
                    style: .continuous
                )
            )
            .accessibilityHidden(true)
    }
}

/// Application icon with a neutral placeholder while the catalog loads or
/// when the bundle cannot be resolved.
struct TillTomorrowApplicationIcon: View {
    let icon: NSImage?
    var size: CGFloat = 32

    /// Blank `NSImage(size:)` placeholders have no representations; real
    /// bundle icons from NSWorkspace always carry at least one.
    private var drawableIcon: NSImage? {
        guard let icon, !icon.representations.isEmpty else {
            return nil
        }
        return icon
    }

    /// The system's generic application icon, matching what Finder shows
    /// for an app whose own icon is unavailable.
    private static let genericApplicationIcon = NSWorkspace.shared.icon(
        for: .applicationBundle
    )

    var body: some View {
        Image(nsImage: drawableIcon ?? Self.genericApplicationIcon)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct TillTomorrowStatusLabel: View {
    let title: String
    let symbol: String
    let tone: TillTomorrowTone

    var body: some View {
        HStack(spacing: TillTomorrowSpacing.xSmall) {
            Image(systemName: symbol)
                .foregroundStyle(tone.color)
                .accessibilityHidden(true)
            Text(title)
                .foregroundStyle(.primary)
        }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, TillTomorrowSpacing.small)
            .padding(.vertical, TillTomorrowSpacing.xSmall)
            .background(
                tone.color.opacity(0.12),
                in: Capsule(style: .continuous)
            )
    }
}

struct StartAtLoginActions: View {
    enum Context {
        case onboarding
        case settings
    }

    @ObservedObject var model: AppModel
    let context: Context

    var body: some View {
        switch model.installationLocationStatus {
        case .outsideApplications:
            if context == .settings,
               model.loginItemStatus == .enabled
                || model.loginItemStatus == .requiresApproval {
                Button("Disable") {
                    model.disableStartAtLogin()
                }
                .accessibilityIdentifier("startAtLogin.disable")
            }
            Button("Show in Finder") {
                model.showInstallationInFinder()
            }
            .accessibilityIdentifier("startAtLogin.showInFinder")
            Button("Check Again") {
                Task { await model.refreshSystemStatuses() }
            }
            .accessibilityIdentifier("startAtLogin.checkAgain")
        case .requiresRelaunch:
            Button("Show in Finder") {
                model.showInstallationInFinder()
            }
            .accessibilityIdentifier("startAtLogin.showInFinder")
            Button("Quit Till Tomorrow") {
                model.quit()
            }
            .accessibilityIdentifier("startAtLogin.quit")
        case .unavailable:
            Button("Check Again") {
                Task { await model.refreshSystemStatuses() }
            }
            .accessibilityIdentifier("startAtLogin.checkAgain")
        case .applications:
            switch model.loginItemStatus {
            case .enabled:
                if context == .settings {
                    Button("Disable") {
                        model.disableStartAtLogin()
                    }
                    .accessibilityIdentifier("startAtLogin.disable")
                }
            case .notRegistered:
                Button("Enable Start at Login") {
                    model.enableStartAtLogin()
                }
                .accessibilityIdentifier("startAtLogin.enable")
            case .requiresApproval, .notFound:
                Button("Open Login Items") {
                    model.openLoginItemSettings()
                }
                .accessibilityIdentifier("startAtLogin.openSettings")
                Button("Check Again") {
                    Task { await model.refreshSystemStatuses() }
                }
                .accessibilityIdentifier("startAtLogin.checkAgain")
            case .unavailable:
                Button("Check Again") {
                    Task { await model.refreshSystemStatuses() }
                }
                .accessibilityIdentifier("startAtLogin.checkAgain")
            }
        }
    }
}

struct TillTomorrowApplicationSummary: View {
    let applications: [SelectedApplication]
    let iconsBySelectionKey: [String: NSImage]

    private var visibleApplications: ArraySlice<SelectedApplication> {
        applications.prefix(ApplicationListFormatter.maximumVisibleItemCount)
    }

    private var names: String {
        ApplicationListFormatter.summary(
            names: applications.map(\.displayName),
            emptyFallback: "No work apps selected"
        )
    }

    var body: some View {
        HStack(spacing: TillTomorrowSpacing.medium) {
            if applications.isEmpty {
                TillTomorrowApplicationIcon(icon: nil, size: 32)
            } else {
                HStack(spacing: -TillTomorrowSpacing.small) {
                    ForEach(Array(visibleApplications.enumerated()), id: \.element.id) {
                        item in
                        let (index, application) = item
                        TillTomorrowApplicationIcon(
                            icon: iconsBySelectionKey[
                                application.stableSelectionKey
                            ],
                            size: 32
                        )
                        .zIndex(Double(visibleApplications.count - index))
                    }
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(names)
                    .font(.callout.weight(.medium))
                    .lineLimit(1)
                Text(applications.count == 1 ? "1 selected app" : "\(applications.count) selected apps")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
