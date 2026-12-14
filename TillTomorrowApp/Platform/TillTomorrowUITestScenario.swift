import AppKit
import Foundation
import TillTomorrowCore

@MainActor
final class TillTomorrowUITestScenarioFixture {
    nonisolated static let environmentKey = "TILL_TOMORROW_UI_TEST_SCENARIO"

    enum Scenario: String {
        case standard
        case delayedStartupRetry
        case loginApproval
        case loginEnabled
        case movedToApplications
        case outsideApplications
        case releaseLifecycle
    }

    private let scenario: Scenario
    private var catalogDiscoveryCount = 0

    init(environment: [String: String]) {
        guard environment[TillTomorrowRuntime.uiTestEnvironmentKey] == "1" else {
            preconditionFailure(
                "UI test scenarios require TILL_TOMORROW_UI_TESTING=1."
            )
        }
        let rawValue = environment[Self.environmentKey]
            ?? Scenario.standard.rawValue
        guard let scenario = Scenario(rawValue: rawValue) else {
            preconditionFailure("Unknown TillTomorrow UI test scenario: \(rawValue)")
        }
        self.scenario = scenario
    }

    var beginsInDelayedStartup: Bool {
        scenario == .delayedStartupRetry
    }

    func discoverApplications() async throws -> [CatalogApplication] {
        catalogDiscoveryCount += 1
        if scenario == .delayedStartupRetry,
           catalogDiscoveryCount == 1 {
            try await Task.sleep(for: .seconds(30))
        }
        if scenario == .releaseLifecycle {
            return try releaseLifecycleApplications()
        }
        guard scenario == .outsideApplications else {
            return []
        }
        return [
            application(
                name: "Studio",
                bundleIdentifier: "com.tilltomorrow.preview.studio",
                path: "/Applications/Studio.app"
            ),
            application(
                name: "Team Messages",
                bundleIdentifier: "com.tilltomorrow.preview.messages",
                path: "/Applications/Team Messages.app"
            ),
            application(
                name: "Work Mail",
                bundleIdentifier: "com.tilltomorrow.preview.mail",
                path: "/Applications/Work Mail.app"
            ),
        ]
    }

    var installationLocationService: InstallationLocationService {
        switch scenario {
        case .outsideApplications:
            InstallationLocationService(
                statusProvider: {
                    .outsideApplications(
                        URL(fileURLWithPath: "/tmp/TillTomorrowUITests/Till Tomorrow.app")
                    )
                }
            )
        case .movedToApplications:
            InstallationLocationService(
                statusProvider: {
                    .requiresRelaunch(
                        URL(fileURLWithPath: "/Applications/Till Tomorrow.app")
                    )
                }
            )
        case .standard, .delayedStartupRetry, .loginApproval, .loginEnabled,
             .releaseLifecycle:
            InstallationLocationService(statusProvider: { .applications })
        }
    }

    var loginItemService: LoginItemService {
        let status: LoginItemService.Status = switch scenario {
        case .loginApproval:
            .requiresApproval
        case .loginEnabled:
            .enabled
        default:
            .notRegistered
        }
        return LoginItemService(statusProvider: { status })
    }

    private func application(
        name: String,
        bundleIdentifier: String,
        path: String
    ) -> CatalogApplication {
        CatalogApplication(
            id: bundleIdentifier,
            selection: SelectedApplication(
                bundleIdentifier: bundleIdentifier,
                bundlePath: path,
                displayName: name,
                developerName: "Till Tomorrow Preview"
            ),
            icon: NSImage(size: NSSize(width: 16, height: 16))
        )
    }

    private func releaseLifecycleApplications() throws
        -> [CatalogApplication]
    {
        let productsDirectory = Bundle.main.bundleURL
            .deletingLastPathComponent()
            .resolvingSymlinksInPath()
            .standardizedFileURL
        let unresolvedFixture = productsDirectory.appendingPathComponent(
            "TillTomorrowFixture.app",
            isDirectory: true
        )
        let fixtureURL = unresolvedFixture
            .resolvingSymlinksInPath()
            .standardizedFileURL
        let isSymbolicLink = (
            try? unresolvedFixture.resourceValues(
                forKeys: [.isSymbolicLinkKey]
            ).isSymbolicLink
        ) ?? false
        guard !isSymbolicLink,
              fixtureURL.deletingLastPathComponent() == productsDirectory,
              Bundle(url: fixtureURL)?.bundleIdentifier
                == "com.firaskafri.tilltomorrow.fixture" else {
            throw TillTomorrowUITestScenarioError.invalidReleaseFixture
        }
        return [
            application(
                name: "Till Tomorrow Fixture",
                bundleIdentifier: "com.firaskafri.tilltomorrow.fixture",
                path: fixtureURL.path
            ),
        ]
    }
}

private enum TillTomorrowUITestScenarioError: Error {
    case invalidReleaseFixture
}
