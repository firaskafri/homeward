import TillTomorrowCore
import SwiftUI

struct ClosingSettingsView: View {
    @ObservedObject var model: AppModel
    @State private var pendingFirmConfirmation = false

    var body: some View {
        Form {
            if let error = model.lastError {
                Section {
                    InlineErrorView(message: error) {
                        model.clearError()
                    }
                }
            }

            Section {
                Picker("Mode", selection: modeBinding) {
                    Text("Gentle Close").tag(CloseMode.gentle)
                    Text("Firm Close").tag(CloseMode.firm)
                }
                .pickerStyle(.radioGroup)
                .accessibilityIdentifier("closing.mode")

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: TillTomorrowSpacing.medium) {
                        gentleComparison
                        firmComparison
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: TillTomorrowSpacing.medium) {
                        gentleComparison
                        firmComparison
                    }
                }
                .padding(.vertical, TillTomorrowSpacing.xSmall)

                if model.configuration.closeMode == .firm {
                    Label(
                        "Unsaved changes can be lost if an app reaches force quit.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.callout)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                // The page introduction lives inside the form rather than in
                // a safe-area inset: an inset gives the grouped form an
                // unbounded ideal height, which stretches the split view
                // and pushes the sidebar out of the window.
                VStack(alignment: .leading, spacing: TillTomorrowSpacing.large) {
                    Text("Choose how work apps close and how much notice you get.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, sectionHeaderOffset)
                        .padding(.top, TillTomorrowSpacing.xSmall)
                    sectionHeader("Closing behavior")
                }
            } footer: {
                Text(
                    "Both modes ask apps to quit normally first. "
                        + "Only Firm Close can force-quit, and only after a visible safety countdown."
                )
            }

            Section {
                Text("Give yourself notice before the work window ends.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Toggle(
                    "15-minute warning",
                    isOn: warningBinding(.fifteenMinute)
                )
                Toggle(
                    "5-minute warning",
                    isOn: warningBinding(.fiveMinute)
                )
                Toggle(
                    "Allow one \(TillTomorrowPolicy.gentleShortcutExtensionMinutes)-minute Gentle extension",
                    isOn: Binding(
                        get: {
                            model.configuration.gentleShortcutExtensionEnabled
                        },
                        set: { enabled in
                            Task {
                                await model.setGentleShortcutExtensionEnabled(
                                    enabled
                                )
                            }
                        }
                    )
                )
                .disabled(model.configuration.closeMode == .firm)
                if model.configuration.closeMode == .firm {
                    Text("Gentle extensions are unavailable while Firm Close is selected.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } header: {
                sectionHeader("Wind-down")
            } footer: {
                Text("Warnings require notification permission. Closing still works without it.")
            }

            Section {
                Label(
                    "A full \(Int(TillTomorrowPolicy.firmGracePeriod))-second countdown always appears before force quit.",
                    systemImage: "timer"
                )
                Label(
                    "Stop Force Quit pauses force quitting for this closed period. "
                        + "It does not make work apps available.",
                    systemImage: "hand.raised"
                )
                .fixedSize(horizontal: false, vertical: true)
                Text("These safeguards cannot be shortened or bypassed.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } header: {
                sectionHeader("Firm safety controls")
            }
        }
        .formStyle(.grouped)
        // Grouped forms inset their section boxes from the scroll edge;
        // these margins place the boxes on the same content column as the
        // other destinations.
        .contentMargins(.horizontal, TillTomorrowSpacing.xLarge - 20, for: .scrollContent)
        .frame(maxWidth: TillTomorrowMetrics.contentMaxWidth + 2 * TillTomorrowSpacing.xLarge)
        .frame(maxWidth: .infinity)
        .navigationTitle("Closing & Warnings")
        .confirmationDialog(
            "Enable Firm Close?",
            isPresented: $pendingFirmConfirmation
        ) {
            Button("Enable Firm Close", role: .destructive) {
                Task { await model.setCloseMode(.firm) }
            }
            Button("Keep Gentle Close", role: .cancel) {}
        } message: {
            Text(
                "Firm Close can discard unsaved changes or interrupt active "
                    + "processes. Till Tomorrow always requests a normal quit and shows "
                    + "a full \(Int(TillTomorrowPolicy.firmGracePeriod))-second countdown first."
            )
        }
        .accessibilityIdentifier("closing.settings")
    }

    /// Grouped-form headers sit inside the section's own inset; pulling them
    /// to the box edge matches the headers on the other destinations.
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(.primary)
            .padding(.leading, sectionHeaderOffset)
            .accessibilityAddTraits(.isHeader)
    }

    /// Measured offset that lands grouped-form header text on the card edge
    /// used by the other destinations (the form's own header inset is 10pt).
    private let sectionHeaderOffset: CGFloat = -10

    private var gentleComparison: some View {
        closingModeCard(
            mode: .gentle,
            title: "Gentle Close",
            symbol: "leaf",
            badge: "Recommended",
            details: [
                ("checkmark", "Requests a normal quit"),
                ("checkmark", "Never force-quits"),
                ("checkmark", "Leaves apps open if they need attention"),
            ],
            isCaution: false
        )
    }

    private var firmComparison: some View {
        closingModeCard(
            mode: .firm,
            title: "Firm Close",
            symbol: "shield.lefthalf.filled",
            badge: "Can force quit",
            details: [
                ("checkmark", "Requests a normal quit first"),
                (
                    "timer",
                    "Shows a \(Int(TillTomorrowPolicy.firmGracePeriod))-second countdown"
                ),
                ("exclamationmark.triangle", "May force-quit apps still running"),
            ],
            isCaution: true
        )
    }

    /// Read-only comparison of the two modes. The native radio group above
    /// remains the single control; the selected mode is highlighted here.
    private func closingModeCard(
        mode: CloseMode,
        title: String,
        symbol: String,
        badge: String,
        details: [(symbol: String, text: String)],
        isCaution: Bool
    ) -> some View {
        let isSelected = model.configuration.closeMode == mode
        return VStack(alignment: .leading, spacing: TillTomorrowSpacing.small) {
            HStack(spacing: TillTomorrowSpacing.small) {
                TillTomorrowIconTile(
                    systemImage: symbol,
                    tone: isSelected ? .rest : .neutral,
                    size: 28
                )
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer(minLength: TillTomorrowSpacing.small)
                TillTomorrowStatusLabel(
                    title: badge,
                    symbol: isCaution ? "exclamationmark.circle" : "star",
                    tone: isCaution ? .attention : .neutral
                )
                .fixedSize()
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(details, id: \.text) { detail in
                    Label(detail.text, systemImage: detail.symbol)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.leading, 36)
        }
        .padding(TillTomorrowSpacing.medium)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            isSelected
                ? TillTomorrowTone.rest.color.opacity(0.08)
                : Color.clear,
            in: RoundedRectangle(
                cornerRadius: TillTomorrowMetrics.cardCornerRadius,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: TillTomorrowMetrics.cardCornerRadius,
                style: .continuous
            )
            .strokeBorder(
                isSelected
                    ? TillTomorrowTone.rest.color
                    : Color.primary.opacity(0.1),
                lineWidth: isSelected ? 1.5 : 1
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
    }

    private var modeBinding: Binding<CloseMode> {
        Binding(
            get: { model.configuration.closeMode },
            set: { mode in
                if mode == .firm {
                    pendingFirmConfirmation = true
                } else {
                    Task { await model.setCloseMode(.gentle) }
                }
            }
        )
    }

    private func warningBinding(
        _ option: WarningLeadTime
    ) -> Binding<Bool> {
        Binding(
            get: {
                switch option {
                case .fifteenMinute:
                    model.configuration.warningPreferences
                        .fifteenMinuteWarningEnabled
                case .fiveMinute:
                    model.configuration.warningPreferences
                        .fiveMinuteWarningEnabled
                }
            },
            set: { value in
                Task { await model.setWarning(option, enabled: value) }
            }
        )
    }
}
