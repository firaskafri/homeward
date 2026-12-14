import AppKit
import TillTomorrowCore
import SwiftUI

struct TodayView: View {
    private enum ActiveSheet: String, Identifiable {
        case noteCapture
        case notesReview
        case customCutoff

        var id: String { rawValue }
    }

    @ObservedObject var model: AppModel
    @State private var activeSheet: ActiveSheet?
    @State private var showTakeDayOffConfirmation = false
    @State private var showReturnToWeeklyConfirmation = false
    @State private var detailsAreExpanded = false
    @FocusState private var primaryActionFocused: Bool
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TillTomorrowSpacing.xLarge) {
                stateHero
                if let explanation = model.todayExplanation {
                    TillTomorrowCard {
                        HStack(alignment: .top) {
                            Text(explanation)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Button("Dismiss") {
                                model.clearTodayExplanation()
                            }
                        }
                    }
                    .accessibilityIdentifier("today.explanation")
                }
                if let lastError = model.lastError {
                    InlineErrorView(message: lastError) {
                        model.clearError()
                    }
                }
                readinessSection
                detailsSection
            }
            .padding(TillTomorrowSpacing.xLarge)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(maxWidth: TillTomorrowMetrics.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Today")
        .confirmationDialog(
            model.pendingPolicyConfirmation?.title ?? "",
            isPresented: Binding(
                get: { model.pendingPolicyConfirmation != nil },
                set: { if !$0 { model.cancelPolicyConfirmation() } }
            )
        ) {
            if let intent = model.pendingPolicyConfirmation {
                Button(
                    intent.actionTitle
                ) {
                    Task { await model.confirmPolicyAction(intent) }
                }
            }
            Button("Cancel", role: .cancel) {
                model.cancelPolicyConfirmation()
            }
        } message: {
            if let intent = model.pendingPolicyConfirmation {
                Text(intent.message(closeMode: model.configuration.closeMode))
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .noteCapture:
                NoteCaptureView(model: model) {
                    activeSheet = nil
                }
            case .notesReview:
                NotesReviewView(model: model) {
                    activeSheet = nil
                }
            case .customCutoff:
                CustomCutoffView(model: model) {
                    activeSheet = nil
                }
            }
        }
        .confirmationDialog(
            TodayActionPresentation.takeDayOffConfirmationTitle,
            isPresented: $showTakeDayOffConfirmation
        ) {
            Button(
                TodayActionPresentation.takeDayOffConfirmationActionTitle,
                role: .destructive
            ) {
                Task { await model.takeTodayOff() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(TodayActionPresentation.takeDayOffConfirmationMessage)
        }
        .confirmationDialog(
            "Return to the weekly schedule and close work apps?",
            isPresented: $showReturnToWeeklyConfirmation
        ) {
            Button("Return & Close", role: .destructive) {
                Task { await model.returnToWeeklySchedule() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                SchedulePresentation.immediateClosingMessage(
                    context: "The weekly schedule is closed now.",
                    closeMode: model.configuration.closeMode
                )
            )
        }
        .accessibilityIdentifier("today.view")
        .onChange(of: model.isSessionActive) { _, isActive in
            if !isActive {
                activeSheet = nil
            }
        }
        .onAppear {
            primaryActionFocused = true
        }
    }

    private var stateHero: some View {
        TillTomorrowCard(padding: TillTomorrowSpacing.large) {
            VStack(alignment: .leading, spacing: TillTomorrowSpacing.large) {
                stateIdentity

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: TillTomorrowSpacing.small) {
                        actionControls
                    }
                    VStack(alignment: .leading, spacing: TillTomorrowSpacing.small) {
                        actionControls
                    }
                }

                Divider()

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: TillTomorrowSpacing.xLarge) {
                        applicationSummary
                        Spacer(minLength: TillTomorrowSpacing.large)
                        transitionSummary
                    }
                    VStack(
                        alignment: .leading,
                        spacing: TillTomorrowSpacing.medium
                    ) {
                        applicationSummary
                        transitionSummary
                    }
                }
            }
        }
        .overlay {
            if colorSchemeContrast == .increased {
                RoundedRectangle(
                    cornerRadius: TillTomorrowMetrics.cardCornerRadius,
                    style: .continuous
                )
                .strokeBorder(stateTone.color.opacity(0.7), lineWidth: 2)
            }
        }
    }

    private var stateIdentity: some View {
        HStack(alignment: .center, spacing: TillTomorrowSpacing.large) {
            TillTomorrowIconTile(
                systemImage: stateSymbol,
                tone: stateTone,
                size: 52
            )

            VStack(alignment: .leading, spacing: TillTomorrowSpacing.xSmall) {
                Text(stateTitle)
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(.primary)
                    .accessibilityAddTraits(.isHeader)
                Text(stateDescription)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("today.state")
    }

    private var applicationSummary: some View {
        TillTomorrowApplicationSummary(
            applications: model.configuration.selectedApplications,
            iconsBySelectionKey: applicationIcons
        )
    }

    private var transitionSummary: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Next change")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(transitionText)
                .font(.callout.weight(.medium))
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var readinessSection: some View {
        VStack(alignment: .leading, spacing: TillTomorrowSpacing.small) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    TillTomorrowSectionHeader(title: "Readiness")
                    Spacer()
                    attentionButton
                }
                VStack(alignment: .leading, spacing: TillTomorrowSpacing.small) {
                    TillTomorrowSectionHeader(title: "Readiness")
                    attentionButton
                }
            }

            TillTomorrowCard(padding: 0) {
                VStack(spacing: 0) {
                    readinessRow(
                        title: "Start at Login",
                        leadingSymbol: "power",
                        presentation: loginReadiness
                    )
                    rowDivider
                    readinessRow(
                        title: "Notifications",
                        leadingSymbol: "bell",
                        presentation: notificationReadiness
                    )
                    rowDivider
                    readinessRow(
                        title: "Work Apps",
                        leadingSymbol: "square.grid.2x2",
                        presentation: applicationReadiness
                    )
                }
            }
        }
    }

    /// Inset on both sides like native grouped-list separators: it starts at
    /// the row title and stops at the row content's trailing edge.
    private var rowDivider: some View {
        Divider()
            .padding(.leading, TillTomorrowSpacing.large + 32 + TillTomorrowSpacing.medium)
            .padding(.trailing, TillTomorrowSpacing.large)
    }

    @ViewBuilder
    private var attentionButton: some View {
        if model.presentationSnapshot.attentionCount > 0 {
            Button(
                "Till Tomorrow Needs Attention (\(model.presentationSnapshot.attentionCount))…"
            ) {
                openPrimaryAttention()
            }
            .controlSize(.small)
            .accessibilityHint(
                "Opens the highest-priority issue that needs action"
            )
        }
    }

    private func readinessRow(
        title: String,
        leadingSymbol: String,
        presentation: ReadinessPresentation
    ) -> some View {
        HStack(alignment: .center, spacing: TillTomorrowSpacing.medium) {
            readinessIdentity(
                title: title,
                leadingSymbol: leadingSymbol,
                presentation: presentation
            )
            .layoutPriority(1)
            Spacer(minLength: TillTomorrowSpacing.small)
            readinessStatus(presentation)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, TillTomorrowSpacing.large)
        .padding(.vertical, TillTomorrowSpacing.medium)
        .accessibilityElement(children: .combine)
    }

    private func readinessIdentity(
        title: String,
        leadingSymbol: String,
        presentation: ReadinessPresentation
    ) -> some View {
        HStack(spacing: TillTomorrowSpacing.medium) {
            TillTomorrowIconTile(
                systemImage: leadingSymbol,
                tone: presentation.tone,
                size: 32
            )
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.body.weight(.medium))
                Text(presentation.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Plain trailing status, as in System Settings rows, so it never reads
    /// as a button beside the row's actual controls.
    private func readinessStatus(
        _ presentation: ReadinessPresentation
    ) -> some View {
        Label {
            Text(presentation.status)
                .foregroundStyle(.secondary)
        } icon: {
            Image(systemName: presentation.symbol)
                .foregroundStyle(presentation.tone.color)
        }
        .font(.callout)
        .fixedSize()
    }

    @ViewBuilder
    private var actionControls: some View {
        primaryAction

        changeTodayMenu

        if model.forceEscalationPaused {
            Button("Resume Firm Closing…") {
                model.requestPolicyConfirmation(.resumeFirmClosing)
            }
        }

        if model.resolvedSchedule.isAvailable,
           model.canRevealNoteContent,
           !model.visibleNotes.isEmpty {
            Button("Review Saved Thoughts (\(model.visibleNotes.count))…") {
                activeSheet = .notesReview
            }
        }
    }

    @ViewBuilder
    private var primaryAction: some View {
        if model.resolvedSchedule.isAvailable {
            Button("End Work Now…") {
                model.requestPolicyConfirmation(.endWorkNow)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .focused($primaryActionFocused)
            .accessibilityIdentifier("today.endWork")
        } else {
            Button("Save a Thought…") {
                activeSheet = .noteCapture
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .focused($primaryActionFocused)
            .accessibilityIdentifier("today.saveThought")
        }
    }

    private var changeTodayMenu: some View {
        Menu(TodayActionPresentation.menuTitle) {
            ForEach(model.todayActions, id: \.self) { action in
                if action == .returnToWeeklySchedule {
                    Divider()
                }
                Button(action.title) {
                    performTodayAction(action)
                }
            }
        }
        .controlSize(.large)
        .fixedSize()
        .accessibilityIdentifier("today.changeToday")
    }

    private var detailsSection: some View {
        TillTomorrowCard {
            DisclosureGroup(isExpanded: $detailsAreExpanded) {
                Grid(
                    alignment: .leading,
                    horizontalSpacing: TillTomorrowSpacing.xLarge,
                    verticalSpacing: TillTomorrowSpacing.medium
                ) {
                    detailRow(
                        title: "Work apps",
                        value: "\(model.configuration.selectedApplications.count)"
                    )
                    detailRow(
                        title: "Closing mode",
                        value: SchedulePresentation.closeModeName(
                            model.configuration.closeMode
                        )
                    )
                    detailRow(title: "Warnings", value: warningSummary)
                    if let activeOverride = model.resolvedSchedule.activeOverride {
                        detailRow(
                            title: "Today only",
                            value: "\(SchedulePresentation.overrideName(activeOverride.kind)) until "
                                + activeOverride.expiresAt.formatted(
                                    date: .abbreviated,
                                    time: .shortened
                                )
                        )
                    }
                    if !model.closingRows.isEmpty {
                        detailRow(
                            title: "Closing apps",
                            value: "\(model.closingRows.count)"
                        )
                    }
                }
                .padding(.top, TillTomorrowSpacing.medium)
            } label: {
                Text("Schedule details")
                    .font(.body.weight(.medium))
            }
        }
        .accessibilityIdentifier("today.details")
    }

    private func detailRow(title: String, value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
            Text(value)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .multilineTextAlignment(.trailing)
        }
    }

    private var stateDescription: String {
        if model.forceEscalationPaused {
            return model.presentationSnapshot.transitionText ?? ""
        }
        if !model.closingRows.isEmpty {
            let count = model.closingRows.count
            return count == 1
                ? "One selected work app has been asked to quit."
                : "\(count) selected work apps have been asked to quit."
        }
        return switch model.resolvedSchedule.phase {
        case .workAvailable:
            "Selected apps are available during this work window."
        case .windingDown:
            "Your work window is ending soon."
        case .workClosed:
            "Your personal apps are still available. You can save a thought without reopening work."
        case .temporarilyExtended:
            "A today-only extension is currently active."
        }
    }

    private var stateTone: TillTomorrowTone {
        scheduleStatus.tone
    }

    private var loginReadiness: ReadinessPresentation {
        .login(
            model.loginItemStatus,
            installation: model.installationLocationStatus,
            readyTitle: "Ready"
        )
    }

    private var notificationReadiness: ReadinessPresentation {
        .notifications(model.notificationStatus, readyTitle: "Ready")
    }

    private var applicationReadiness: ReadinessPresentation {
        let applications = model.configuration.selectedApplications
        let unresolvedCount = applications.count(where: { !$0.isResolvable })
        if applications.isEmpty {
            return ReadinessPresentation(
                status: "Needs setup",
                detail: "Choose at least one work app.",
                symbol: "exclamationmark.circle.fill",
                tone: .attention
            )
        }
        if unresolvedCount > 0 {
            let detail = unresolvedCount == 1
                ? "One app needs to be selected again."
                : "\(unresolvedCount) apps need to be selected again."
            return ReadinessPresentation(
                status: "Needs attention",
                detail: detail,
                symbol: "exclamationmark.circle.fill",
                tone: .attention
            )
        }
        return ReadinessPresentation(
            status: "Ready",
            detail: applications.count == 1
                ? "One work app is selected."
                : "\(applications.count) work apps are selected.",
            symbol: "checkmark.circle.fill",
            tone: .ready
        )
    }

    private var stateTitle: String {
        model.presentationSnapshot.title
    }

    private var scheduleStatus: ScheduleStatusPresentation {
        if model.forceEscalationPaused {
            return ScheduleStatusPresentation(
                title: model.presentationSnapshot.title,
                badgeTitle: "Paused",
                symbol: "pause.circle",
                tone: .rest
            )
        }
        return SchedulePresentation.status(
            schedule: model.resolvedSchedule,
            closingCount: model.closingRows.count
        )
    }

    private var stateSymbol: String {
        scheduleStatus.symbol
    }

    private var transitionText: String {
        model.presentationSnapshot.transitionText
            ?? "No transition is available"
    }

    private var warningSummary: String {
        var values: [String] = []
        if model.configuration.warningPreferences.fifteenMinuteWarningEnabled {
            values.append("15 min")
        }
        if model.configuration.warningPreferences.fiveMinuteWarningEnabled {
            values.append("5 min")
        }
        return values.isEmpty ? "Off" : values.joined(separator: ", ")
    }

    private var applicationIcons: [String: NSImage] {
        model.catalog.reduce(into: [:]) { result, application in
            result[application.selection.stableSelectionKey] =
                application.icon
        }
    }

    private func openPrimaryAttention() {
        switch model.primaryAttentionDestination {
        case .workApps:
            model.requestRoute(.workApps)
        case .savedThoughts:
            model.requestRoute(.savedThoughts)
        case .settings, .none:
            openSettings()
        }
    }

    private func performTodayAction(
        _ action: TodayActionPresentation.Action
    ) {
        switch action {
        case let .extend(minutes):
            Task { await model.createExtension(minutes: minutes) }
        case .chooseCutoff:
            activeSheet = .customCutoff
        case .makeAvailable:
            Task { await model.makeWorkAvailableNow() }
        case .takeDayOff:
            showTakeDayOffConfirmation = true
        case .returnToWeeklySchedule:
            if model.returnToWeeklyScheduleRequiresImmediateClose {
                showReturnToWeeklyConfirmation = true
            } else {
                Task { await model.returnToWeeklySchedule() }
            }
        }
    }
}
