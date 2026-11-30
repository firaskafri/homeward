import SwiftUI

struct ManagementView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var navigation: HomewardNavigationState

    var body: some View {
        NavigationSplitView {
            List(selection: $navigation.selection) {
                ForEach(HomewardRoute.allCases) { destination in
                    Label(destination.rawValue, systemImage: destination.symbol)
                        .badge(badgeCount(for: destination))
                        .tag(destination)
                        .accessibilityIdentifier(
                            "navigation.\(destination.rawValue)"
                        )
                }
            }
            .listStyle(.sidebar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                sidebarStatus
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 212, max: 260)
        } detail: {
            destinationView(navigation.selection ?? .today)
        }
        .frame(minWidth: 720, minHeight: 540)
        .accessibilityIdentifier("management.window")
    }

    private func badgeCount(for destination: HomewardRoute) -> Int {
        destination == .savedThoughts ? model.availableNotesCount : 0
    }

    private var sidebarStatus: some View {
        VStack(alignment: .leading, spacing: HomewardSpacing.xSmall) {
            Label {
                Text(model.presentationSnapshot.title)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: scheduleStatus.symbol)
                    .foregroundStyle(scheduleStatus.tone.color)
            }
            Text(
                model.presentationSnapshot.transitionText
                    ?? "No transition is available"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(HomewardSpacing.medium)
        .background(
            HomewardSurface.cardFill,
            in: RoundedRectangle(
                cornerRadius: HomewardMetrics.cardCornerRadius,
                style: .continuous
            )
        )
        .padding(.horizontal, HomewardSpacing.small)
        .padding(.bottom, HomewardSpacing.small)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("sidebar.status")
    }

    private var scheduleStatus: ScheduleStatusPresentation {
        SchedulePresentation.status(
            schedule: model.resolvedSchedule,
            closingCount: model.closingRows.count
        )
    }

    @ViewBuilder
    private func destinationView(_ destination: HomewardRoute) -> some View {
        switch destination {
        case .today:
            TodayView(model: model)
        case .schedule:
            ScheduleEditorView(model: model)
        case .workApps:
            AppPickerView(model: model)
        case .closing:
            ClosingSettingsView(model: model)
        case .savedThoughts:
            NotesReviewView(
                model: model,
                isEmbedded: true,
                onClose: { navigation.select(.today) }
            )
            .navigationTitle("Saved Thoughts")
        }
    }
}
