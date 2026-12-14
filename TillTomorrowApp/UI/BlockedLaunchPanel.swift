import AppKit
import TillTomorrowCore
import SwiftUI

@MainActor
final class BlockedLaunchPanelController: NSWindowController {
    init(
        model: AppModel,
        availabilityText: String
    ) {
        let panel = TillTomorrowPanelFactory.make(
            title: "Work App Closed",
            size: NSSize(width: 560, height: 360),
            minimumSize: NSSize(width: 480, height: 300),
            resizable: true,
            floatsAcrossSpaces: true
        )
        let view = BlockedLaunchView(
            model: model,
            availabilityText: availabilityText,
            close: { [weak panel] in panel?.close() }
        )
        panel.contentViewController = NSHostingController(rootView: view)
        super.init(window: panel)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func show() {
        window?.center()
        window?.orderFrontRegardless()
    }

}

private struct BlockedLaunchView: View {
    @ObservedObject var model: AppModel
    let availabilityText: String
    let close: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                TillTomorrowPanelHeader(
                    title: "A work app was closed",
                    message: "Till Tomorrow closed a work app you opened outside your work window.",
                    systemImage: "doc",
                    tone: .rest
                )

                TillTomorrowCard(padding: TillTomorrowSpacing.medium) {
                    VStack(alignment: .leading, spacing: TillTomorrowSpacing.medium) {
                        Label(availabilityText, systemImage: "calendar.badge.clock")
                            .font(.headline)
                            .accessibilityElement(children: .combine)

                        Divider()

                        Text(
                            "If it opens again while work is closed, it will be asked to quit again. Your weekly schedule has not changed."
                        )
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let error = model.lastError {
                    InlineErrorView(message: error) {
                        model.clearError()
                    }
                }

                if model.canUseGentleShortcutExtension {
                    Button {
                        close()
                        model.requestPolicyConfirmation(
                            .gentleShortcutExtension,
                            routeToToday: true
                        )
                    } label: {
                        Text(
                            "Make All Work Apps Available for "
                                + "\(TillTomorrowPolicy.gentleShortcutExtensionMinutes) Minutes…"
                        )
                    }
                    .accessibilityHint(
                        "Opens confirmation for a today-only availability change affecting all selected work apps"
                    )
                }

                Divider()

                HStack {
                    Button("Save a Thought…") {
                        close()
                        model.showNoteCapture()
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityHint(
                        "Closes this message and opens a note editor"
                    )

                    Spacer()

                    Button("Close") {
                        close()
                    }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityHint("Leaves the current schedule unchanged")
                }
            }
            .padding(TillTomorrowSpacing.xLarge)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollIndicators(.visible)
        .frame(minWidth: 460, minHeight: 280)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("blockedLaunch.panel")
    }

}
