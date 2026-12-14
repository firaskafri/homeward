import Foundation
import TillTomorrowCore

enum TillTomorrowRuntime {
    nonisolated static let productionBundleIdentifier = "com.firaskafri.tilltomorrow"
    nonisolated static let nativeTestEnvironmentKey = "TILL_TOMORROW_TESTING"
    nonisolated static let uiTestEnvironmentKey = "TILL_TOMORROW_UI_TESTING"
    nonisolated static let xctestConfigurationEnvironmentKey =
        "XCTestConfigurationFilePath"
    static let testShellBundleIdentifier =
        "com.firaskafri.tilltomorrow.testshell"
    static let testShellStorageArgument = "--tilltomorrow-shell-storage="
    static let testShellScenarioArgument = "--tilltomorrow-shell-runtime="
    static let testReadyFileArgument = "--tilltomorrow-test-ready-file="
    static let uiTestStorageArgument = "--tilltomorrow-ui-test-storage="
    static let uiTestScenarioArgument = "--tilltomorrow-ui-test-scenario="

    static func resolvedEnvironment(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        arguments: [String] = ProcessInfo.processInfo.arguments,
        bundleIdentifier: String? = Bundle.main.bundleIdentifier
    ) -> [String: String] {
        var resolved = environment
        if arguments.contains(where: { $0.hasPrefix("--homeward-") }) {
            // A stale runner may pass its storage override only in argv.
            // Mark it as obsolete rather than ever falling back to real data.
            resolved["HOMEWARD_TESTING"] = "1"
        }
        if bundleIdentifier == testShellBundleIdentifier {
            resolved[uiTestEnvironmentKey] = "1"
            if let storage = argumentValue(
                prefix: testShellStorageArgument,
                arguments: arguments
            ) {
                resolved["TILL_TOMORROW_STORAGE_DIRECTORY"] = storage
            }
            if let scenario = argumentValue(
                prefix: testShellScenarioArgument,
                arguments: arguments
            ) {
                resolved[TillTomorrowUITestScenarioFixture.environmentKey] =
                    scenario
            }
        }
        if isAutomatedTest(environment: resolved) {
            if let storage = argumentValue(
                prefix: uiTestStorageArgument,
                arguments: arguments
            ) {
                resolved["TILL_TOMORROW_STORAGE_DIRECTORY"] = storage
            }
            if let scenario = argumentValue(
                prefix: uiTestScenarioArgument,
                arguments: arguments
            ) {
                resolved[TillTomorrowUITestScenarioFixture.environmentKey] =
                    scenario
            }
            if let readyFile = argumentValue(
                prefix: testReadyFileArgument,
                arguments: arguments
            ) {
                resolved["TILL_TOMORROW_TEST_READY_FILE"] = readyFile
            }
        }
        return resolved
    }

    nonisolated static func isAutomatedTest(environment: [String: String]) -> Bool {
        environment[nativeTestEnvironmentKey] == "1"
            || environment[uiTestEnvironmentKey] == "1"
            || environment[xctestConfigurationEnvironmentKey] != nil
    }

    nonisolated static func hasLegacyAutomation(environment: [String: String]) -> Bool {
        environment.keys.contains { $0.hasPrefix("HOMEWARD_") }
    }

    // An alternate store or preview may not use its saved policy against the
    // user's applications. This does not enable parsing test harness arguments.
    nonisolated static func requiresIsolation(environment: [String: String]) -> Bool {
        isAutomatedTest(environment: environment)
            || hasLegacyAutomation(environment: environment)
            || environment["TILL_TOMORROW_STORAGE_DIRECTORY"] != nil
            || environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    // Only this combination may inspect the legacy installation or import
    // from it. In particular a Release UI test uses the real bundle ID.
    nonisolated static func usesProductionIdentity(
        environment: [String: String],
        bundleIdentifier: String? = Bundle.main.bundleIdentifier
    ) -> Bool {
        bundleIdentifier == productionBundleIdentifier
            && !requiresIsolation(environment: environment)
    }

    private static func argumentValue(
        prefix: String,
        arguments: [String]
    ) -> String? {
        guard let argument = arguments.first(where: {
            $0.hasPrefix(prefix)
        }) else {
            return nil
        }
        let value = String(argument.dropFirst(prefix.count))
        return value.isEmpty ? nil : value
    }
}

struct ControlledApplicationIdentity {
    let bundleIdentifier: String
    let bundlePath: String
    private let canonicalBundlePath: String
    private let canonicalProductsPath: String

    init(bundleIdentifier: String, bundlePath: String) {
        self.bundleIdentifier = bundleIdentifier
        let bundleURL = URL(fileURLWithPath: bundlePath)
            .standardizedFileURL
        self.bundlePath = bundleURL.path
        canonicalBundlePath = bundleURL
            .resolvingSymlinksInPath()
            .standardizedFileURL
            .path
        canonicalProductsPath = bundleURL
            .deletingLastPathComponent()
            .resolvingSymlinksInPath()
            .standardizedFileURL
            .path
    }

    func matches(
        bundleIdentifier: String?,
        bundleURL: URL?
    ) -> Bool {
        guard bundleIdentifier == self.bundleIdentifier,
              let bundleURL else {
            return false
        }
        let standardized = bundleURL.standardizedFileURL
        let canonical = standardized
            .resolvingSymlinksInPath()
            .standardizedFileURL
        let isSymbolicLink = (
            try? standardized.resourceValues(
                forKeys: [.isSymbolicLinkKey]
            ).isSymbolicLink
        ) ?? false
        return !isSymbolicLink
            && standardized.path == bundlePath
            && canonical.path == canonicalBundlePath
            && canonical.deletingLastPathComponent().path
                == canonicalProductsPath
    }
}

enum RunningApplicationControlPolicy {
    case userSelections
    case only(ControlledApplicationIdentity)

    private static let fixtureBundleIdentifier =
        "com.firaskafri.tilltomorrow.fixture"

    static func fixtureIdentity(
        productsDirectoryURL: URL
    ) -> ControlledApplicationIdentity {
        ControlledApplicationIdentity(
            bundleIdentifier: fixtureBundleIdentifier,
            bundlePath: productsDirectoryURL
                .appendingPathComponent("TillTomorrowFixture.app")
                .path
        )
    }

    static func forRuntime(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        tillTomorrowBundleURL: URL = Bundle.main.bundleURL
    ) -> RunningApplicationControlPolicy {
        if TillTomorrowRuntime.requiresIsolation(environment: environment) {
            return .only(fixtureIdentity(
                productsDirectoryURL:
                    tillTomorrowBundleURL.deletingLastPathComponent()
            ))
        }

        return .userSelections
    }

    func permits(
        bundleIdentifier: String?,
        bundleURL: URL?
    ) -> Bool {
        switch self {
        case .userSelections:
            return bundleIdentifier.map {
                !SelectedApplication.protectedBundleIdentifiers.contains($0)
            } ?? true
        case let .only(identity):
            return identity.matches(
                bundleIdentifier: bundleIdentifier,
                bundleURL: bundleURL
            )
        }
    }
}
