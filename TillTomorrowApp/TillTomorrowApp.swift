import AppKit
import SwiftUI
import TillTomorrowCore

enum TillTomorrowRoute: String, CaseIterable, Identifiable {
    case today = "Today"
    case schedule = "Schedule"
    case workApps = "Work Apps"
    case closing = "Closing & Warnings"
    case savedThoughts = "Saved Thoughts"

    var id: Self { self }

    var symbol: String {
        switch self {
        case .today:
            "doc"
        case .schedule:
            "calendar"
        case .workApps:
            "square.grid.2x2"
        case .closing:
            "power"
        case .savedThoughts:
            "note.text"
        }
    }
}

@MainActor
final class TillTomorrowNavigationState: ObservableObject {
    @Published var selection: TillTomorrowRoute? = .today
    private var mainWindowPresenter: (() -> Void)?
    private var hasPendingMainWindowRequest = false

    func select(_ route: TillTomorrowRoute) {
        selection = route
    }

    func requestMainWindow(_ route: TillTomorrowRoute = .today) {
        select(route)
        guard let mainWindowPresenter else {
            hasPendingMainWindowRequest = true
            return
        }
        mainWindowPresenter()
    }

    func installMainWindowPresenter(
        _ presenter: @escaping () -> Void
    ) {
        mainWindowPresenter = presenter
        guard hasPendingMainWindowRequest else {
            return
        }
        hasPendingMainWindowRequest = false
        presenter()
    }
}

@main
@MainActor
enum TillTomorrowLaunch {
    static func main() {
        // Keep this observation alive through the entire SwiftUI run loop.
        var observation: NSKeyValueObservation?
        defer { observation?.invalidate() }
        run(
            environment: TillTomorrowRuntime.resolvedEnvironment(),
            bundleIdentifier: Bundle.main.bundleIdentifier,
            observeAndCheckLegacy: {
                let workspace = NSWorkspace.shared
                // Observe the running list, which includes LSUIElement agents.
                // Subscribe before checking it so a later launch isn't missed.
                observation = workspace.observe(\.runningApplications) { workspace, _ in
                    guard Self.hasLegacyApp(in: workspace) else { return }
                    DispatchQueue.main.async {
                        TillTomorrowLog.lifecycle.notice("Previous app launched; quitting Till Tomorrow")
                        NSApplication.shared.terminate(nil)
                    }
                }
                let blocked = hasLegacyApp(in: workspace)
                if blocked { observation?.invalidate() }
                return blocked
            },
            reportConflict: {
                let application = NSApplication.shared
                let alert = NSAlert()
                alert.messageText = "Another development copy is running"
                alert.informativeText = "Quit the earlier copy of Homeward or Till Tomorrow, then reopen this copy. No settings or saved thoughts were changed by this launch."
                alert.addButton(withTitle: "Quit Till Tomorrow")
                application.activate(ignoringOtherApps: true)
                alert.runModal()
            },
            importPreferences: TillTomorrowPreferenceKeys.importLegacy,
            launch: TillTomorrowApp.main
        )
    }

    // Keep the decision outside App.init: even the default window's launch
    // behavior consults storage, before the application delegate bootstraps.
    static func run(
        environment: [String: String],
        bundleIdentifier: String?,
        observeAndCheckLegacy: () -> Bool,
        reportConflict: () -> Void,
        importPreferences: () -> Void,
        launch: () -> Void
    ) {
        guard !TillTomorrowRuntime.hasLegacyAutomation(environment: environment) else {
            TillTomorrowLog.lifecycle.error("Obsolete test or storage overrides; refusing to launch")
            return
        }
        if TillTomorrowRuntime.usesProductionIdentity(
            environment: environment, bundleIdentifier: bundleIdentifier
        ) {
            guard !observeAndCheckLegacy() else {
                reportConflict()
                return
            }
            importPreferences()
        }
        launch()
    }

    private nonisolated static func hasLegacyApp(in workspace: NSWorkspace) -> Bool {
        workspace.runningApplications.contains { isLegacyIdentity($0.bundleIdentifier) }
    }

    nonisolated static func isLegacyIdentity(_ bundleIdentifier: String?) -> Bool {
        bundleIdentifier == SelectedApplication.legacyAppBundleIdentifier
    }
}

struct TillTomorrowApp: App {
    @NSApplicationDelegateAdaptor(TillTomorrowApplicationDelegate.self)
    private var applicationDelegate
    @StateObject private var model: AppModel
    @StateObject private var navigation: TillTomorrowNavigationState
    private let presentsMainWindowOnLaunch: Bool

    init() {
        let environment = TillTomorrowRuntime.resolvedEnvironment()
        let isTestShell = Bundle.main.bundleIdentifier
            == TillTomorrowRuntime.testShellBundleIdentifier
        presentsMainWindowOnLaunch =
            !isTestShell && TillTomorrowRepository.shouldPresentMainWindow(
                environment: environment
            )
        let instance: AppModel
        do {
            instance = try AppModel.makeDefault(environment: environment)
        } catch {
            fatalError("Till Tomorrow built-in defaults are invalid: \(error)")
        }
        let navigationState = TillTomorrowNavigationState()
        _model = StateObject(wrappedValue: instance)
        _navigation = StateObject(wrappedValue: navigationState)
        if isTestShell {
            navigationState.requestMainWindow()
        }
        instance.installRouteHandler { route in
            navigationState.requestMainWindow(route)
        }
        instance.installSensitivePresentationDismissalHandler {
            if navigationState.selection == .savedThoughts {
                navigationState.select(.today)
            }
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(
                model: model,
                navigation: navigation
            )
        } label: {
            MenuBarLabel(
                model: model,
                navigation: navigation,
                applicationDelegate: applicationDelegate
            )
        }
        .menuBarExtraStyle(.menu)

        Window("Till Tomorrow", id: "tilltomorrow") {
            RootView(
                model: model,
                navigation: navigation
            )
        }
        .defaultSize(width: 820, height: 680)
        .defaultLaunchBehavior(
            presentsMainWindowOnLaunch ? .presented : .suppressed
        )
        .commands {
            TillTomorrowCommands(model: model)
        }

        Settings {
            GeneralSettingsView(model: model)
                .disabled(!model.isPolicyMutationEnabled)
        }
    }
}
