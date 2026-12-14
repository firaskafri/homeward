import AppKit
import TillTomorrowCore
import SwiftUI
import UniformTypeIdentifiers

struct AppPickerView: View {
    @ObservedObject var model: AppModel
    /// Onboarding supplies its own step heading, so the page introduction
    /// is shown only in the main window.
    var showsIntroduction = true
    @State private var searchText = ""
    @State private var pendingSelection: SelectedApplication?
    @State private var pendingSelectionRevision: Int?

    var body: some View {
        // The catalog List has an unbounded ideal height; pinning the page to
        // the available space keeps the split view from growing past the
        // window and displacing its content.
        GeometryReader { availableSpace in
            pageContent
                .frame(
                    width: availableSpace.size.width,
                    height: availableSpace.size.height,
                    alignment: .top
                )
        }
        .navigationTitle("Work Apps")
        .dropDestination(for: URL.self) { urls, _ in
            let applicationURLs = urls.filter {
                $0.pathExtension.lowercased() == "app"
            }
            guard !applicationURLs.isEmpty else {
                return false
            }
            let requiresConfirmation = requiresImmediateCloseConfirmation
            guard !requiresConfirmation || confirmImmediateClose() else {
                return false
            }
            let initialRevision = model.policyRevision
            Task { @MainActor in
                var revision = initialRevision
                for url in applicationURLs {
                    if await model.addApplication(
                        at: url,
                        expectedRevision: revision,
                        confirmsImmediateClose: requiresConfirmation
                    ) {
                        revision = model.policyRevision
                    }
                }
            }
            return true
        }
        .accessibilityIdentifier("apps.view")
        .confirmationDialog(
            "Add and close this work app now?",
            isPresented: pendingSelectionConfirmation
        ) {
            Button("Add & Close", role: .destructive) {
                if let pendingSelection {
                    let revision = pendingSelectionRevision
                    Task {
                        await model.addApplication(
                            pendingSelection,
                            expectedRevision: revision,
                            confirmsImmediateClose: true
                        )
                    }
                }
                pendingSelection = nil
                pendingSelectionRevision = nil
            }
            Button("Cancel", role: .cancel) {
                pendingSelection = nil
                pendingSelectionRevision = nil
            }
        } message: {
            Text(immediateCloseConsequence)
        }
        .task {
            await model.refreshCatalog()
        }
    }

    private var pageContent: some View {
        VStack(alignment: .leading, spacing: TillTomorrowSpacing.large) {
            if showsIntroduction {
                TillTomorrowPageIntroduction(
                    text: "Till Tomorrow manages only the apps you select. "
                        + "Everything else stays untouched."
                )
            }

            if let error = model.lastError {
                InlineErrorView(message: error) {
                    model.clearError()
                }
            }

            selectedApplications

            VStack(alignment: .leading, spacing: TillTomorrowSpacing.small) {
                catalogHeading

                VStack(spacing: 0) {
                    // Shares the row insets below so the search glyph lines
                    // up with app icons and the button with the switches.
                    HStack(spacing: TillTomorrowSpacing.medium) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                            .frame(width: 32)
                            .accessibilityHidden(true)
                        TextField("Search applications", text: $searchText)
                            .textFieldStyle(.plain)
                            .accessibilityLabel("Search available applications")
                            .accessibilityIdentifier("apps.search")
                        chooseButton
                            .controlSize(.small)
                            .fixedSize()
                    }
                    .padding(.leading, TillTomorrowSpacing.large)
                    // Measured: list rows place the switches 25pt from the
                    // card edge; the button uses the same inset so both share
                    // one trailing edge.
                    .padding(.trailing, 25)
                    .padding(.vertical, TillTomorrowSpacing.small)

                    Divider()

                    catalogContent
                }
                .background(
                    TillTomorrowSurface.cardFill,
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
                        TillTomorrowSurface.cardBorder(increasedContrast: false)
                    )
                }
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: TillTomorrowMetrics.cardCornerRadius,
                        style: .continuous
                    )
                )

                Label(
                    "You can also drop application files here.",
                    systemImage: "arrow.down.app"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityElement(children: .combine)
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .padding(TillTomorrowSpacing.xLarge)
        .frame(maxWidth: TillTomorrowMetrics.contentMaxWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var catalogHeading: some View {
        TillTomorrowSectionHeader(
            title: "Available applications",
            detail: "Turn an app on to manage it. Selected apps are listed first."
        )
    }

    private var chooseButton: some View {
        Button("Choose Application…") {
            chooseApplication()
        }
        .accessibilityIdentifier("apps.choose")
    }

    @ViewBuilder
    private var catalogContent: some View {
        if model.isCatalogLoading {
            VStack(spacing: 10) {
                ProgressView()
                    .controlSize(.small)
                Text("Looking for applications on this Mac…")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 180)
            .accessibilityElement(children: .combine)
        } else if model.catalogHealth == .unavailable {
            ContentUnavailableView {
                Label(
                    "Applications could not be found",
                    systemImage: "exclamationmark.triangle"
                )
            } description: {
                Text(
                    "Existing verified selections were kept. "
                        + "Try discovery again or choose an application directly."
                )
            } actions: {
                Button("Retry") {
                    Task { await model.refreshCatalog() }
                }
                Button("Choose Application…") {
                    chooseApplication()
                }
            }
            .frame(maxWidth: .infinity, minHeight: 180)
        } else if filteredCatalog.isEmpty {
            ContentUnavailableView {
                Label(
                    searchText.isEmpty ? "No applications found" : "No matches",
                    systemImage: searchText.isEmpty
                        ? "square.grid.2x2"
                        : "magnifyingglass"
                )
            } description: {
                Text(
                    searchText.isEmpty
                        ? "Choose an application directly or drop its app file here."
                        : "Try another search or choose the application directly."
                )
            } actions: {
                Button("Choose Application…") {
                    chooseApplication()
                }
            }
            .frame(maxWidth: .infinity, minHeight: 180)
        } else {
            List(filteredCatalog) { application in
                applicationRow(application)
                    .listRowSeparator(.visible)
                    .listRowInsets(
                        EdgeInsets(
                            top: TillTomorrowSpacing.small,
                            leading: TillTomorrowSpacing.large,
                            bottom: TillTomorrowSpacing.small,
                            trailing: TillTomorrowSpacing.large
                        )
                    )
                    .alignmentGuide(.listRowSeparatorTrailing) { dimensions in
                        dimensions.width
                    }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // Shrinks to fit short catalogs and scrolls within the
            // remaining space when the Mac has many applications.
            .frame(
                minHeight: 120,
                maxHeight: CGFloat(max(filteredCatalog.count, 3)) * 49
            )
        }
    }

    private var filteredCatalog: [CatalogApplication] {
        let matches: [CatalogApplication]
        if searchText.isEmpty {
            matches = model.catalog
        } else {
            matches = model.catalog.filter {
                $0.selection.displayName.localizedCaseInsensitiveContains(searchText)
                    || ($0.selection.developerName?
                        .localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        return matches.sorted { lhs, rhs in
            let lhsSelected = isSelected(lhs.selection)
            let rhsSelected = isSelected(rhs.selection)
            if lhsSelected != rhsSelected {
                return lhsSelected
            }
            return lhs.selection.displayName.localizedStandardCompare(
                rhs.selection.displayName
            ) == .orderedAscending
        }
    }

    private var browserIsSelected: Bool {
        model.configuration.selectedApplications.contains { application in
            application.bundleIdentifier.map(
                ApplicationCatalog.browserBundleIdentifiers.contains
            ) ?? false
        }
    }

    @ViewBuilder
    private func applicationRow(_ application: CatalogApplication) -> some View {
        let isSelected = isSelected(application.selection)
        HStack(spacing: TillTomorrowSpacing.medium) {
            TillTomorrowApplicationIcon(icon: application.icon, size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(application.selection.displayName)
                    .font(.body.weight(isSelected ? .medium : .regular))
                if let developer = application.selection.developerName,
                   !developer.isEmpty {
                    Text(developer)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if catalogRequiresPathDisambiguation(application) {
                    Text(application.selection.bundlePath)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            Spacer(minLength: TillTomorrowSpacing.medium)
            Toggle(
                application.selection.displayName,
                isOn: Binding(
                    get: { isSelected },
                    set: { selected in
                        let revision = model.policyRevision
                        let requiresConfirmation =
                            requiresImmediateCloseConfirmation
                        Task {
                            if selected {
                                if requiresConfirmation {
                                    pendingSelection = application.selection
                                    pendingSelectionRevision =
                                        revision
                                } else {
                                    await model.addApplication(
                                        application.selection,
                                        expectedRevision: revision
                                    )
                                }
                            } else if let existing = selectedApplication(
                                matching: application.selection
                            ) {
                                await model.removeApplication(
                                    id: existing.id,
                                    expectedRevision: revision
                                )
                            }
                        }
                    }
                )
            )
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
            .accessibilityLabel(application.selection.displayName)
            .accessibilityValue(isSelected ? "Selected" : "Not selected")
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apps.row.\(application.id)")
    }

    private var selectedApplications: some View {
        VStack(alignment: .leading, spacing: TillTomorrowSpacing.small) {
            HStack(alignment: .firstTextBaseline) {
                Text("Selected work apps")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text("\(model.configuration.selectedApplications.count)")
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                TillTomorrowStatusLabel(
                    title: hasResolvableApplication
                        ? "Ready"
                        : "Required",
                    symbol: hasResolvableApplication
                        ? "checkmark.circle.fill"
                        : "exclamationmark.circle.fill",
                    tone: hasResolvableApplication
                        ? .ready
                        : .attention
                )
            }

            if model.configuration.selectedApplications.isEmpty {
                TillTomorrowCard(padding: TillTomorrowSpacing.medium) {
                    HStack(spacing: TillTomorrowSpacing.medium) {
                        TillTomorrowIconTile(
                            systemImage: "plus.app",
                            tone: .neutral,
                            size: 32
                        )
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Choose at least one work app")
                                .font(.body.weight(.medium))
                            Text("Turn on an app below or choose one from your Applications folder.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
            } else {
                LazyVGrid(
                    columns: [
                        GridItem(
                            .adaptive(minimum: 210),
                            spacing: TillTomorrowSpacing.small
                        ),
                    ],
                    alignment: .leading,
                    spacing: TillTomorrowSpacing.small
                ) {
                    ForEach(model.configuration.selectedApplications) { application in
                        selectedApplicationCard(application)
                    }
                }
            }

            if browserIsSelected {
                Label(
                    "A selected browser means every profile and window. "
                        + "Use a separate browser for personal browsing.",
                    systemImage: "globe"
                )
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var hasResolvableApplication: Bool {
        model.configuration.selectedApplications.contains {
            $0.isResolvable && !$0.isProtected
        }
    }

    private func selectedApplicationCard(
        _ application: SelectedApplication
    ) -> some View {
        TillTomorrowCard(padding: TillTomorrowSpacing.small) {
            HStack(spacing: TillTomorrowSpacing.small) {
                TillTomorrowApplicationIcon(
                    icon: catalogIcon(for: application),
                    size: 28
                )

                VStack(alignment: .leading, spacing: 0) {
                    Text(application.displayName)
                        .font(.callout.weight(.medium))
                        .lineLimit(2)
                    if !application.isResolvable {
                        Label("Needs reselection", systemImage: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(TillTomorrowTone.attention.color)
                    }
                }

                Spacer(minLength: TillTomorrowSpacing.xSmall)

                Menu {
                    if !application.isResolvable {
                        Button("Reselect…") {
                            chooseReplacement(for: application.id)
                        }
                    }
                    Button("Remove", role: .destructive) {
                        let revision = model.policyRevision
                        Task {
                            await model.removeApplication(
                                id: application.id,
                                expectedRevision: revision
                            )
                        }
                    }
                    .accessibilityLabel("Remove \(application.displayName)")
                } label: {
                    Image(systemName: "ellipsis")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .accessibilityLabel("Actions for \(application.displayName)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private func catalogIcon(
        for application: SelectedApplication
    ) -> NSImage? {
        model.catalog.first(where: {
            selectionsMatch($0.selection, application)
        })?.icon
    }

    private func isSelected(_ application: SelectedApplication) -> Bool {
        selectedApplication(matching: application) != nil
    }

    private func selectedApplication(
        matching application: SelectedApplication
    ) -> SelectedApplication? {
        model.configuration.selectedApplications.first {
            selectionsMatch($0, application)
        }
    }

    private func selectionsMatch(
        _ lhs: SelectedApplication,
        _ rhs: SelectedApplication
    ) -> Bool {
        guard lhs.stableSelectionKey == rhs.stableSelectionKey else {
            return false
        }
        if lhs.bundleIdentifier != nil, rhs.bundleIdentifier != nil {
            return standardizedPath(lhs.bundlePath)
                == standardizedPath(rhs.bundlePath)
        }
        return true
    }

    private func catalogRequiresPathDisambiguation(
        _ application: CatalogApplication
    ) -> Bool {
        model.catalog.filter { candidate in
            candidate.selection.displayName
                == application.selection.displayName
                || (
                    application.selection.bundleIdentifier != nil
                        && candidate.selection.bundleIdentifier
                            == application.selection.bundleIdentifier
                )
        }.count > 1
    }

    private func standardizedPath(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.path
    }

    private func chooseApplication() {
        let panel = applicationPanel(
            title: "Choose a Work Application",
            prompt: "Choose",
            allowsMultipleSelection: true
        )
        guard panel.runModal() == .OK,
              !panel.urls.isEmpty
        else {
            return
        }
        let requiresConfirmation = requiresImmediateCloseConfirmation
        guard !requiresConfirmation || confirmImmediateClose() else {
            return
        }
        let initialRevision = model.policyRevision
        Task { @MainActor in
            var revision = initialRevision
            for url in panel.urls {
                if await model.addApplication(
                    at: url,
                    expectedRevision: revision,
                    confirmsImmediateClose: requiresConfirmation
                ) {
                    revision = model.policyRevision
                }
            }
        }
    }

    private var requiresImmediateCloseConfirmation: Bool {
        model.configuration.completedOnboarding
            && !model.resolvedSchedule.isAvailable
    }

    private func confirmImmediateClose() -> Bool {
        let alert = NSAlert()
        alert.messageText = "Add and close selected work apps now?"
        alert.informativeText = immediateCloseConsequence
        alert.addButton(withTitle: "Add & Close")
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn
    }

    private var immediateCloseConsequence: String {
        SchedulePresentation.immediateClosingMessage(
            context: "The current time is closed.",
            closeMode: model.configuration.closeMode
        )
    }

    private func chooseReplacement(for id: UUID) {
        let panel = applicationPanel(
            title: "Reselect Work Application",
            prompt: "Reselect",
            allowsMultipleSelection: false
        )
        guard panel.runModal() == .OK,
              let url = panel.url
        else {
            return
        }
        let requiresConfirmation = requiresImmediateCloseConfirmation
        guard !requiresConfirmation || confirmImmediateClose() else {
            return
        }
        let revision = model.policyRevision
        Task {
            await model.replaceApplication(
                id: id,
                with: url,
                expectedRevision: revision,
                confirmsImmediateClose: requiresConfirmation
            )
        }
    }

    private var pendingSelectionConfirmation: Binding<Bool> {
        Binding(
            get: { pendingSelection != nil },
            set: { if !$0 { pendingSelection = nil } }
        )
    }

    private func applicationPanel(
        title: String,
        prompt: String,
        allowsMultipleSelection: Bool
    ) -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.title = title
        panel.prompt = prompt
        panel.allowsMultipleSelection = allowsMultipleSelection
        panel.allowedContentTypes = [.applicationBundle]
        return panel
    }
}
