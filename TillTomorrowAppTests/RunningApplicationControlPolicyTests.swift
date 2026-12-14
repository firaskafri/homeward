import Foundation
import TillTomorrowCore
import Testing
@testable import TillTomorrow

// 1 - Name: Running application control policy test file.
// 2 - Description: Verifies typed test-environment isolation and fixture-only
//     lifecycle control while normal launches use non-protected selections.
// 3 - Assumptions: Automated runtimes are identified and empty launch
//     arguments are rejected before lifecycle control.
// 4 - Expectations: Automated tests are fixture-only and normal runs reject
//     protected applications at the final control boundary.

/// 1 - Name: Running application control policy suite.
/// 2 - Description: Exercises test argument isolation and the identity
///     allowlists enforced immediately before lifecycle operations.
/// 3 - Assumptions: Bundle path and identifier must both match the policy's
///     canonical identity.
/// 4 - Expectations: Mismatched identities cannot be activated, normally
///     terminated, or force-terminated through the controller.
@Suite("Running application control policy")
@MainActor
struct RunningApplicationControlPolicyTests {
    /// 1 - Name: Production identity launch ordering.
    /// 2 - Description: Records the decision sequence before SwiftUI, its window query, and model construction.
    /// 3 - Assumptions: Running legacy identity, reporting, import, and entry are injected, not performed.
    /// 4 - Expectations: A conflict only reports; otherwise the check precedes preference import and launch.
    @Test
    func legacyConflictPrecedesImportAndLaunch() {
        for blocked in [false, true] {
            var calls: [String] = []
            TillTomorrowLaunch.run(
                environment: [:], bundleIdentifier: "com.firaskafri.tilltomorrow",
                observeAndCheckLegacy: { calls.append("observe"); return blocked },
                reportConflict: { calls.append("report") },
                importPreferences: { calls.append("import") },
                launch: { calls.append("launch") }
            )
            #expect(calls == (blocked ? ["observe", "report"] : ["observe", "import", "launch"]))
        }
        #expect(TillTomorrowLaunch.isLegacyIdentity("com.firaskafri.homeward"))
        #expect(!TillTomorrowLaunch.isLegacyIdentity("com.firaskafri.tilltomorrow"))
        #expect(!TillTomorrowLaunch.isLegacyIdentity("com.firaskafri.homeward.fixture"))
        #expect(!TillTomorrowLaunch.isLegacyIdentity(nil))
    }

    /// 1 - Name: Test and custom-storage identity isolation.
    /// 2 - Description: Simulates each test host, the shell, and custom storage entry without launching an application.
    /// 3 - Assumptions: Release UI tests retain the production app's bundle identifier.
    /// 4 - Expectations: No non-production launch probes the real workspace or touches legacy preferences.
    @Test
    func isolatedLaunchSkipsLegacyDomainsAndProcesses() {
        let production = "com.firaskafri.tilltomorrow"
        let cases: [(String?, [String: String])] = [
            (production, [TillTomorrowRuntime.nativeTestEnvironmentKey: "1"]),
            (production, [TillTomorrowRuntime.uiTestEnvironmentKey: "1"]),
            (production, [TillTomorrowRuntime.xctestConfigurationEnvironmentKey: ""]),
            (production, ["TILL_TOMORROW_STORAGE_DIRECTORY": "/tmp/isolated"]),
            (production, ["TILL_TOMORROW_STORAGE_DIRECTORY": ""]),
            (production, ["XCODE_RUNNING_FOR_PREVIEWS": "1"]),
            (TillTomorrowRuntime.testShellBundleIdentifier, [:]),
            (nil, [:]), ("com.example.other", [:]),
        ]
        for (identity, environment) in cases {
            var calls: [String] = []
            TillTomorrowLaunch.run(
                environment: environment, bundleIdentifier: identity,
                observeAndCheckLegacy: { calls.append("observe"); return true },
                reportConflict: { calls.append("report") },
                importPreferences: { calls.append("import") },
                launch: { calls.append("launch") }
            )
            #expect(calls == ["launch"])
        }
    }

    /// 1 - Name: Obsolete automation refuses to launch.
    /// 2 - Description: Simulates an old runner invoking the renamed app with stale environment or storage arguments.
    /// 3 - Assumptions: Obsolete storage must not be translated into a usable path or ignored in favor of production.
    /// 4 - Expectations: Neither SwiftUI startup nor legacy import or workspace observation takes place.
    @Test
    func obsoleteAutomationDoesNotEnterEitherRuntime() {
        let production = TillTomorrowRuntime.productionBundleIdentifier
        let inputs: [([String: String], [String])] = [
            (["HOMEWARD_STORAGE_DIRECTORY": "/tmp/old"], []),
            (["HOMEWARD_UI_TESTING": "1"], []),
            (["HOMEWARD_TESTING": "", TillTomorrowRuntime.nativeTestEnvironmentKey: "1"], []),
            ([:], ["--homeward-ui-test-storage=/tmp/old"]),
        ]
        for (raw, arguments) in inputs {
            let environment = TillTomorrowRuntime.resolvedEnvironment(
                environment: raw, arguments: arguments, bundleIdentifier: production
            )
            #expect(!TillTomorrowRuntime.usesProductionIdentity(
                environment: environment, bundleIdentifier: production
            ))
            var calls: [String] = []
            TillTomorrowLaunch.run(
                environment: environment, bundleIdentifier: production,
                observeAndCheckLegacy: { calls.append("observe"); return true },
                reportConflict: { calls.append("report") },
                importPreferences: { calls.append("import") },
                launch: { calls.append("launch") }
            )
            #expect(calls.isEmpty)
        }
    }

    /// 1 - Name: Missing-only allowlisted legacy preferences.
    /// 2 - Description: Derives changes from literal property-list values in two synthetic domains.
    /// 3 - Assumptions: Login registrations, notifications, and window restoration are not app presentation preferences.
    /// 4 - Expectations: Only the onboarding index and menu preference copy, once; current choices and false survive.
    @Test
    func importsOnlyMissingPresentationPreferences() {
        let source: [String: Any] = [
            "onboardingStep": 3, "showNextTransitionTime": false, "showRemainingTime": true,
            "loginItemEnabled": true, "notificationAuthorization": "authorized", "NSWindow Frame": "saved",
        ]
        let additions = TillTomorrowPreferenceKeys.additions(to: [:], from: source)
        #expect(Set(additions.keys) == ["onboardingStep", "showNextTransitionTime"])
        #expect(additions["onboardingStep"] as? Int == 3)
        #expect(additions["showNextTransitionTime"] as? Bool == false)
        #expect(TillTomorrowPreferenceKeys.additions(to: additions, from: source).isEmpty)

        let preserved = TillTomorrowPreferenceKeys.additions(
            to: ["onboardingStep": 0, "showNextTransitionTime": true], from: source
        )
        #expect(preserved.isEmpty)
        let fallback = TillTomorrowPreferenceKeys.additions(to: [:], from: ["showRemainingTime": true])
        #expect(fallback["showNextTransitionTime"] as? Bool == true)
        let currentAlias = TillTomorrowPreferenceKeys.additions(to: ["showRemainingTime": true], from: source)
        #expect(currentAlias["showNextTransitionTime"] as? Bool == true)
    }

    /// 1 - Name: Invalid legacy presentation values.
    /// 2 - Description: Rejects property-list coercions and onboarding indices outside the supported step range.
    /// 3 - Assumptions: Synthetic inputs may be malformed; a missing option is preferable to guessing user intent.
    /// 4 - Expectations: A boolean is not an index, a number is not a toggle, and unknown values are never copied.
    @Test
    func rejectsMalformedPresentationPreferences() {
        for value: Any in [true, "2", 2.0, -1, 5] as [Any] {
            #expect(TillTomorrowPreferenceKeys.additions(to: [:], from: ["onboardingStep": value]).isEmpty)
        }
        for value: Any in [1, "true"] as [Any] {
            #expect(TillTomorrowPreferenceKeys.additions(to: [:], from: ["showRemainingTime": value]).isEmpty)
        }
    }

    /// 1 - Name: Per-model ephemeral presentation state.
    /// 2 - Description: Exercises independent model preferences and the UI harness's explicit onboarding seed.
    /// 3 - Assumptions: Models use lazy, isolated repositories and are never started in this test.
    /// 4 - Expectations: Test models share neither state nor a defaults domain, and invalid seeds start at step one.
    @Test
    func testPresentationStateIsIsolated() throws {
        let fixture = AppModelFixture()
        defer { fixture.remove() }
        let repository = TillTomorrowRepository(directoryURL: fixture.directoryURL)
        let first = try AppModel(repository: repository)
        first.onboardingStep = 3
        first.showNextTransitionTime = true
        let second = try AppModel(repository: repository)
        #expect(second.onboardingStep == 0)
        #expect(!second.showNextTransitionTime)
        #expect(TillTomorrowPreferenceKeys.testOnboardingStep(arguments: ["-onboardingStep", "4"]) == 4)
        #expect(TillTomorrowPreferenceKeys.testOnboardingStep(arguments: ["-onboardingStep", "5"]) == 0)
        #expect(TillTomorrowPreferenceKeys.testOnboardingStep(arguments: ["-onboardingStep"]) == 0)
    }

    /// 1 - Name: UI-test argument isolation.
    /// 2 - Description: Resolves typed shell arguments only for the shell bundle and release arguments only in an automated runtime.
    /// 3 - Assumptions: UI test launch environments can be incomplete before SwiftUI app initialization.
    /// 4 - Expectations: Test hosts receive deterministic isolation while an ordinary production launch ignores test-only arguments.
    @Test
    func testArgumentsApplyOnlyToAutomatedBundles() {
        let arguments = [
            "TillTomorrowTestShell",
            "--tilltomorrow-shell-storage=/tmp/tilltomorrow-shell",
            "--tilltomorrow-shell-runtime=outsideApplications",
            "--tilltomorrow-test-ready-file=/tmp/tilltomorrow-ready",
        ]
        let shell = TillTomorrowRuntime.resolvedEnvironment(
            environment: [:],
            arguments: arguments,
            bundleIdentifier: TillTomorrowRuntime.testShellBundleIdentifier
        )
        let production = TillTomorrowRuntime.resolvedEnvironment(
            environment: [:],
            arguments: arguments,
            bundleIdentifier: "com.firaskafri.tilltomorrow"
        )
        let emptyShellArguments = TillTomorrowRuntime.resolvedEnvironment(
            environment: [:],
            arguments: [
                "TillTomorrowTestShell",
                "--tilltomorrow-shell-storage=",
                "--tilltomorrow-shell-runtime=",
            ],
            bundleIdentifier: TillTomorrowRuntime.testShellBundleIdentifier
        )
        let releaseTest = TillTomorrowRuntime.resolvedEnvironment(
            environment: [TillTomorrowRuntime.uiTestEnvironmentKey: "1"],
            arguments: [
                "Till Tomorrow",
                "--tilltomorrow-ui-test-storage=/tmp/release-e2e",
                "--tilltomorrow-ui-test-scenario=releaseLifecycle",
                "--tilltomorrow-test-ready-file=/tmp/release-ready",
            ],
            bundleIdentifier: "com.firaskafri.tilltomorrow"
        )

        #expect(shell[TillTomorrowRuntime.uiTestEnvironmentKey] == "1")
        #expect(
            shell["TILL_TOMORROW_STORAGE_DIRECTORY"]
                == "/tmp/tilltomorrow-shell"
        )
        #expect(
            shell[TillTomorrowUITestScenarioFixture.environmentKey]
                == "outsideApplications"
        )
        #expect(
            shell["TILL_TOMORROW_TEST_READY_FILE"]
                == "/tmp/tilltomorrow-ready"
        )
        #expect(production.isEmpty)
        #expect(
            emptyShellArguments["TILL_TOMORROW_STORAGE_DIRECTORY"] == nil
        )
        #expect(
            emptyShellArguments[
                TillTomorrowUITestScenarioFixture.environmentKey
            ] == nil
        )
        #expect(
            releaseTest["TILL_TOMORROW_STORAGE_DIRECTORY"]
                == "/tmp/release-e2e"
        )
        #expect(
            releaseTest[TillTomorrowUITestScenarioFixture.environmentKey]
                == "releaseLifecycle"
        )
        #expect(
            releaseTest["TILL_TOMORROW_TEST_READY_FILE"]
                == "/tmp/release-ready"
        )
    }

    /// 1 - Name: Automated runtime fixture allowlist.
    /// 2 - Description: Builds each automated-test policy and checks the
    ///     adjacent fixture's exact identity.
    /// 3 - Assumptions: Xcode places TillTomorrow and TillTomorrowFixture in the same
    ///     build-products directory.
    /// 4 - Expectations: Only that fixture is permitted; Slack, Cursor, and a
    ///     copied fixture are rejected.
    @Test
    func automatedRuntimeAllowsOnlyAdjacentFixture() {
        let tillTomorrowURL = URL(
            fileURLWithPath: "/tmp/TillTomorrowBuild/Debug/Till Tomorrow.app"
        )
        let fixtureURL = URL(
            fileURLWithPath: "/tmp/TillTomorrowBuild/Debug/TillTomorrowFixture.app"
        )
        let testEnvironments = [
            ["TILL_TOMORROW_TESTING": "1"],
            ["TILL_TOMORROW_UI_TESTING": "1"],
            ["TILL_TOMORROW_STORAGE_DIRECTORY": "/tmp/standalone-store"],
            ["XCODE_RUNNING_FOR_PREVIEWS": "1"],
            [
                "XCTestConfigurationFilePath":
                    "/tmp/test.xctestconfiguration",
            ],
        ]

        for environment in testEnvironments {
            let policy = RunningApplicationControlPolicy.forRuntime(
                environment: environment,
                tillTomorrowBundleURL: tillTomorrowURL
            )

            #expect(policy.permits(
                bundleIdentifier: "com.firaskafri.tilltomorrow.fixture",
                bundleURL: fixtureURL
            ))
            #expect(!policy.permits(
                bundleIdentifier: "com.example.fixture-copy",
                bundleURL: fixtureURL
            ))
            #expect(!policy.permits(
                bundleIdentifier: "com.firaskafri.tilltomorrow.fixture",
                bundleURL: URL(fileURLWithPath: "/tmp/TillTomorrowFixture.app")
            ))
            #expect(!policy.permits(
                bundleIdentifier: "com.tinyspeck.slackmacgap",
                bundleURL: URL(fileURLWithPath: "/Applications/Slack.app")
            ))
            #expect(!policy.permits(
                bundleIdentifier: "com.todesktop.230313mzl4w4u92",
                bundleURL: URL(fileURLWithPath: "/Applications/Cursor.app")
            ))
        }
    }

    /// 1 - Name: Normal runtime application control.
    /// 2 - Description: Builds the runtime policy without an automated-test
    ///     environment and revalidates protected identities.
    /// 3 - Assumptions: Users choose their managed applications in TillTomorrow.
    /// 4 - Expectations: The controller permits ordinary selections and
    ///     rejects Cursor even if a crafted selection reaches this boundary.
    @Test
    func normalRuntimeAllowsOnlyUnprotectedSelections() {
        let policy = RunningApplicationControlPolicy.forRuntime(
            environment: [:],
            tillTomorrowBundleURL: URL(fileURLWithPath: "/tmp/Till Tomorrow.app")
        )

        #expect(policy.permits(
            bundleIdentifier: "com.example.work",
            bundleURL: URL(fileURLWithPath: "/Applications/Work.app")
        ))
        #expect(policy.permits(
            bundleIdentifier: "com.example.communication",
            bundleURL: URL(fileURLWithPath: "/Applications/Communication.app")
        ))
        #expect(!policy.permits(
            bundleIdentifier: SelectedApplication.cursorBundleIdentifier,
            bundleURL: URL(fileURLWithPath: "/Applications/Cursor.app")
        ))
    }

    /// 1 - Name: Automated fixture symlink rejection.
    /// 2 - Description: Places a symbolic link at the otherwise expected adjacent fixture path.
    /// 3 - Assumptions: A copied or redirected fixture must not inherit the automated lifecycle allowlist.
    /// 4 - Expectations: The final policy rejects the symlink even when its bundle identifier matches.
    @Test
    func automatedRuntimeRejectsSymlinkedFixture() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let products = root.appendingPathComponent(
            "Release",
            isDirectory: true
        )
        let target = root.appendingPathComponent(
            "ActualFixture.app",
            isDirectory: true
        )
        let fixture = products.appendingPathComponent(
            "TillTomorrowFixture.app",
            isDirectory: true
        )
        try FileManager.default.createDirectory(
            at: products,
            withIntermediateDirectories: true
        )
        try FileManager.default.createDirectory(
            at: target,
            withIntermediateDirectories: true
        )
        try FileManager.default.createSymbolicLink(
            at: fixture,
            withDestinationURL: target
        )
        defer { try? FileManager.default.removeItem(at: root) }

        let policy = RunningApplicationControlPolicy.forRuntime(
            environment: ["TILL_TOMORROW_TESTING": "1"],
            tillTomorrowBundleURL: products.appendingPathComponent("Till Tomorrow.app")
        )

        #expect(!policy.permits(
            bundleIdentifier: "com.firaskafri.tilltomorrow.fixture",
            bundleURL: fixture
        ))
    }
}
