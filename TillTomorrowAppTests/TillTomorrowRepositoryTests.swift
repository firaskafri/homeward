import Foundation
import Testing
@testable import TillTomorrow
import TillTomorrowCore

// 1 - Name: TillTomorrow repository test file.
// 2 - Description: Verifies isolated file migration, launch visibility, validation, and backup restoration.
// 3 - Assumptions: Each test uses a unique temporary storage directory and no production data.
// 4 - Expectations: Repository reads validate domain invariants and explicit recovery restores the prior document.

/// 1 - Name: TillTomorrow repository suite.
/// 2 - Description: Covers synchronous launch policy and validated configuration and notes persistence boundaries.
/// 3 - Assumptions: Atomic storage behavior is exercised through isolated repository instances.
/// 4 - Expectations: Corrupt or invalid state fails open and valid recovery candidates restore deterministically.
@Suite("TillTomorrow repository")
@MainActor
struct TillTomorrowRepositoryTests {
    /// 1 - Name: Initial window launch policy.
    /// 2 - Description: Chooses visible startup for new or corrupt state and quiet startup after completed setup.
    /// 3 - Assumptions: The synchronous launch decision reads the same validated configuration format as the repository.
    /// 4 - Expectations: Missing and corrupt files present a window; a completed configuration suppresses it.
    @Test
    func initialWindowLaunchPolicy() async throws {
        let fixture = AppModelFixture()
        defer { fixture.remove() }
        #expect(TillTomorrowRepository.shouldPresentMainWindow(
            directoryURL: fixture.directoryURL
        ))

        var configuration = try TillTomorrowConfiguration.initial()
        configuration.onboardingScheduleConfirmed = true
        configuration.completedOnboarding = true
        _ = try await TillTomorrowRepository(
            directoryURL: fixture.directoryURL
        ).saveConfiguration(configuration)
        #expect(!TillTomorrowRepository.shouldPresentMainWindow(
            directoryURL: fixture.directoryURL
        ))

        try Data("corrupt".utf8).write(
            to: fixture.directoryURL.appendingPathComponent(
                "configuration.json"
            )
        )
        #expect(TillTomorrowRepository.shouldPresentMainWindow(
            directoryURL: fixture.directoryURL
        ))
    }

    /// 1 - Name: Repository validates decoded configuration.
    /// 2 - Description: Writes a syntactically valid but protected selection directly to storage.
    /// 3 - Assumptions: Persisted configuration is untrusted and decoding enforces domain invariants.
    /// 4 - Expectations: Repository load rejects the protected persisted policy.
    @Test
    func repositoryValidatesDecodedConfiguration() async throws {
        let fixture = AppModelFixture()
        defer { fixture.remove() }
        try FileManager.default.createDirectory(
            at: fixture.directoryURL,
            withIntermediateDirectories: true
        )
        var configuration = try TillTomorrowConfiguration.initial()
        configuration.selectedApplications = [
            SelectedApplication(
                bundleIdentifier: "com.apple.finder",
                bundlePath: "/System/Library/CoreServices/Finder.app",
                displayName: "Finder"
            ),
        ]
        let data = try JSONEncoder().encode(configuration)
        try data.write(
            to: fixture.directoryURL.appendingPathComponent("configuration.json")
        )
        let repository = TillTomorrowRepository(directoryURL: fixture.directoryURL)

        await #expect(throws: ConfigurationError.protectedApplicationSelection(
            "com.apple.finder"
        )) {
            _ = try await repository.loadConfiguration()
        }
    }

    /// 1 - Name: Notes backup restoration.
    /// 2 - Description: Restores the last validated notes document through repository recovery APIs.
    /// 3 - Assumptions: A second successful save creates an explicit previous-document candidate.
    /// 4 - Expectations: Recovery replaces active notes without changing configuration storage.
    @Test
    func repositoryRestoresPreviousNotes() async throws {
        let fixture = AppModelFixture()
        defer { fixture.remove() }
        let repository = TillTomorrowRepository(directoryURL: fixture.directoryURL)
        let first = try NotesDocument(
            notes: [TomorrowNote(text: "First")]
        )
        let second = try NotesDocument(
            notes: [TomorrowNote(text: "Second")]
        )
        _ = try await repository.saveNotes(first)
        _ = try await repository.saveNotes(second)
        let candidate = try #require(
            try await repository.notesRecoveryCandidate()
        )

        _ = try await repository.replaceNotesDuringRecovery(candidate)

        #expect(try await repository.loadNotes() == first)
    }

    /// 1 - Name: Byte-preserving first import and repeat launch.
    /// 2 - Description: Imports the two documents and their previous versions but not unrelated data.
    /// 3 - Assumptions: Both names live beneath an injected temporary Application Support directory.
    /// 4 - Expectations: The launch probe is read-only, all bytes survive, and a second launch does not replay old state.
    @Test
    func importsDocumentsOnce() async throws {
        let fixture = MigrationFixture()
        defer { fixture.remove() }
        let old = TillTomorrowRepository(directoryURL: fixture.legacy)
        let initial = try TillTomorrowConfiguration.initial()
        var configured = initial
        configured.completedOnboarding = true
        configured.onboardingScheduleConfirmed = true
        let first = try NotesDocument(notes: [TomorrowNote(text: "First")])
        let second = try NotesDocument(notes: [TomorrowNote(text: "Second")])
        try await old.saveConfiguration(initial)
        try await old.saveConfiguration(configured)
        try await old.saveNotes(first)
        try await old.saveNotes(second)
        try Data([0xff]).write(to: fixture.legacy.appendingPathComponent("unrelated"))
        let original = try fixture.contents(of: fixture.legacy)

        #expect(fixture.presentsWindow())
        #expect(!fixture.currentExists)
        let imported = fixture.repository()
        #expect(!fixture.currentExists)
        #expect(try await imported.loadConfiguration() == configured)
        #expect(try await imported.configurationRecoveryCandidate() == initial)
        #expect(try await imported.loadNotes() == second)
        #expect(try await imported.notesRecoveryCandidate() == first)
        #expect(try fixture.contents(of: fixture.current) == original.filter { $0.key != "unrelated" })
        #expect(!fixture.presentsWindow())

        try await imported.resetNotes()
        #expect(try await fixture.repository().loadNotes() == NotesDocument())
        #expect(try fixture.contents(of: fixture.legacy) == original)
    }

    /// 1 - Name: Damaged primary recovery after import.
    /// 2 - Description: Transfers malformed settings alongside a valid prior document.
    /// 3 - Assumptions: Import copies bytes, not decoded or silently repaired values.
    /// 4 - Expectations: Loading fails open and explicit restore works without touching the legacy files.
    @Test
    func corruptImportSupportsNormalRecovery() async throws {
        let fixture = MigrationFixture()
        defer { fixture.remove() }
        let initial = try TillTomorrowConfiguration.initial()
        let old = TillTomorrowRepository(directoryURL: fixture.legacy)
        try await old.saveConfiguration(initial)
        try await old.saveConfiguration(initial)
        try Data("invalid".utf8).write(to: fixture.legacy.appendingPathComponent("configuration.json"))
        let original = try fixture.contents(of: fixture.legacy)

        let imported = fixture.repository()
        await #expect(throws: (any Error).self) { try await imported.loadConfiguration() }
        #expect(fixture.presentsWindow())
        let backup = try #require(try await imported.configurationRecoveryCandidate())
        try await imported.replaceConfigurationDuringRecovery(backup)
        #expect(try await imported.loadConfiguration() == initial)
        #expect(try fixture.contents(of: fixture.legacy) == original)
    }

    /// 1 - Name: Missing source and independent current state.
    /// 2 - Description: Exercises a new installation and a current domain that contains notes but no configuration.
    /// 3 - Assumptions: The presence of the current domain, not a particular JSON file, disarms import.
    /// 4 - Expectations: Clean reads create nothing; partial current data is never overwritten or merged with old settings.
    @Test
    func missingSourceAndExistingDestination() async throws {
        let fixture = MigrationFixture()
        defer { fixture.remove() }
        #expect(try await fixture.repository().loadConfiguration() == nil)
        #expect(!FileManager.default.fileExists(atPath: fixture.root.path))
        let notes = try NotesDocument(notes: [TomorrowNote(text: "New only")])
        try await TillTomorrowRepository(directoryURL: fixture.current).saveNotes(notes)
        try await TillTomorrowRepository(directoryURL: fixture.legacy).saveConfiguration(.initial())
        let original = try fixture.contents(of: fixture.current)
        #expect(try await fixture.repository().loadConfiguration() == nil)
        #expect(try await fixture.repository().loadNotes() == notes)
        #expect(try fixture.contents(of: fixture.current) == original)
    }

    /// 1 - Name: Independent current document health.
    /// 2 - Description: Replaces the current notes with a symlink after settings have already loaded.
    /// 3 - Assumptions: A notes-only problem must not invalidate the verified app-closing policy.
    /// 4 - Expectations: Settings remain available, but the reader rejects the linked notes and a reset cannot erase their target.
    @Test
    func currentNotesFailureIsSeparateFromSettings() async throws {
        let fixture = MigrationFixture()
        defer { fixture.remove() }
        let repository = fixture.repository()
        let initial = try TillTomorrowConfiguration.initial()
        try await repository.saveConfiguration(initial)
        let target = fixture.root.appendingPathComponent("elsewhere")
        let bytes = try JSONEncoder().encode(NotesDocument(notes: [TomorrowNote(text: "Elsewhere")]))
        try bytes.write(to: target)
        try FileManager.default.createSymbolicLink(
            at: fixture.current.appendingPathComponent("notes.json"), withDestinationURL: target
        )
        #expect(try await fixture.repository().loadConfiguration() == initial)
        await #expect(throws: (any Error).self) { try await repository.loadNotes() }
        await #expect(throws: (any Error).self) { try await repository.resetNotes() }
        #expect(try Data(contentsOf: target) == bytes)
    }

    /// 1 - Name: Interrupted import and retry.
    /// 2 - Description: Places an unreadable document shape after a valid config, then repairs it externally.
    /// 3 - Assumptions: A directory in place of regular notes is a deterministic read failure, even under privileged test hosts.
    /// 4 - Expectations: No new domain, no partial settings, and no fresh-setup writes until a complete retry is possible.
    @Test
    func failureLeavesNoPartialDestination() async throws {
        let fixture = MigrationFixture()
        defer { fixture.remove() }
        let initial = try TillTomorrowConfiguration.initial()
        try await TillTomorrowRepository(directoryURL: fixture.legacy).saveConfiguration(initial)
        let configURL = fixture.legacy.appendingPathComponent("configuration.json")
        let bytes = try Data(contentsOf: configURL)
        let bad = fixture.legacy.appendingPathComponent("notes.json")
        try FileManager.default.createDirectory(at: bad, withIntermediateDirectories: false)
        let pending = fixture.repository()
        await #expect(throws: (any Error).self) { try await pending.loadConfiguration() }
        await #expect(throws: (any Error).self) { try await pending.replaceConfigurationDuringRecovery(initial) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: fixture.root.path) == ["Homeward"])
        #expect(try Data(contentsOf: configURL) == bytes)
        try FileManager.default.removeItem(at: bad)
        #expect(try await pending.loadConfiguration() == initial)
    }

    /// 1 - Name: Links at both migration boundaries.
    /// 2 - Description: Substitutes links for the legacy/current directory or for one of its document entries.
    /// 3 - Assumptions: All link targets, including the missing one, are inside a disposable fixture.
    /// 4 - Expectations: Neither import nor recovery writes follow links or turn dangling links into missing state.
    @Test(arguments: ["old-folder", "old-file", "dangling-old-file", "new-folder", "new-file"])
    func rejectsLinkedDomainsAndDocuments(_ link: String) async throws {
        let fixture = MigrationFixture()
        defer { fixture.remove() }
        let fm = FileManager.default
        let target = fixture.root.appendingPathComponent("outside")
        var complete = try TillTomorrowConfiguration.initial()
        complete.completedOnboarding = true
        complete.onboardingScheduleConfirmed = true
        try await TillTomorrowRepository(directoryURL: target).saveConfiguration(complete)
        let original = try fixture.contents(of: target)
        let domain = link.hasPrefix("new-") ? fixture.current : fixture.legacy
        if link.hasSuffix("folder") {
            try fm.createSymbolicLink(at: domain, withDestinationURL: target)
        } else {
            try fm.createDirectory(at: domain, withIntermediateDirectories: false)
            try fm.createSymbolicLink(
                at: domain.appendingPathComponent("configuration.json"),
                withDestinationURL: target.appendingPathComponent(link.hasPrefix("dangling") ? "missing" : "configuration.json")
            )
        }
        #expect(fixture.presentsWindow())
        let imported = fixture.repository()
        await #expect(throws: (any Error).self) { try await imported.loadConfiguration() }
        await #expect(throws: (any Error).self) { try await imported.replaceConfigurationDuringRecovery(.initial()) }
        #expect(try fixture.contents(of: target) == original)
        if domain == fixture.legacy { #expect(!fixture.currentExists) }
    }

    /// 1 - Name: Nonproduction storage isolation.
    /// 2 - Description: Resolves the repository in automated hosts, the test shell, and with malformed overrides.
    /// 3 - Assumptions: A failing provider records any attempt to resolve a user Application Support path.
    /// 4 - Expectations: Window decisions, loads, and recovery writes never even query the real support location.
    @Test
    func refusesRealStorageWithoutTestOverride() async throws {
        let production = "com.firaskafri.tilltomorrow"
        let cases: [(String, [String: String])] = [
            (production, ["TILL_TOMORROW_TESTING": "1"]),
            (production, ["TILL_TOMORROW_UI_TESTING": "1"]),
            (production, ["XCTestConfigurationFilePath": "test"]),
            (production, ["XCODE_RUNNING_FOR_PREVIEWS": "1"]),
            ("com.firaskafri.tilltomorrow.testshell", [:]),
            (production, ["TILL_TOMORROW_STORAGE_DIRECTORY": ""]),
            (production, ["TILL_TOMORROW_STORAGE_DIRECTORY": "relative/path"]),
        ]
        let unexpected: @Sendable () throws -> URL = {
            Issue.record("Unexpected Application Support lookup")
            throw CocoaError(.fileReadNoPermission)
        }
        for (identity, env) in cases {
            #expect(TillTomorrowRepository.shouldPresentMainWindow(
                environment: env, bundleIdentifier: identity, applicationSupport: unexpected
            ))
            let isolated = TillTomorrowRepository(
                environment: env, bundleIdentifier: identity, applicationSupport: unexpected
            )
            await #expect(throws: (any Error).self) { try await isolated.loadConfiguration() }
            await #expect(throws: (any Error).self) { try await isolated.replaceNotesDuringRecovery(NotesDocument()) }
        }
    }

    /// 1 - Name: Explicit storage remains a standalone domain.
    /// 2 - Description: Gives a test runtime a storage override whose sibling looks like a legacy installation.
    /// 3 - Assumptions: Overrides are exact directories, not parents of production or legacy domains.
    /// 4 - Expectations: No migration is attempted and writes affect only the override.
    @Test
    func overrideDoesNotImportFromNeighbor() async throws {
        let fixture = MigrationFixture()
        defer { fixture.remove() }
        let initial = try TillTomorrowConfiguration.initial()
        try await TillTomorrowRepository(directoryURL: fixture.legacy).saveConfiguration(initial)
        let bytes = try fixture.contents(of: fixture.legacy)
        let env = ["TILL_TOMORROW_TESTING": "1", "TILL_TOMORROW_STORAGE_DIRECTORY": fixture.current.path]
        let isolated = TillTomorrowRepository(environment: env, bundleIdentifier: "com.firaskafri.tilltomorrow") {
            Issue.record("Unexpected Application Support lookup")
            throw CocoaError(.fileReadNoPermission)
        }
        #expect(try await isolated.loadConfiguration() == nil)
        #expect(!fixture.currentExists)
        let notes = try NotesDocument(notes: [TomorrowNote(text: "Isolated")])
        try await isolated.saveNotes(notes)
        #expect(try await TillTomorrowRepository(directoryURL: fixture.current).loadNotes() == notes)
        #expect(try fixture.contents(of: fixture.legacy) == bytes)
    }
}

private struct MigrationFixture {
    let root = AppModelFixture().directoryURL
    var legacy: URL { root.appendingPathComponent("Homeward", isDirectory: true) }
    var current: URL { root.appendingPathComponent("TillTomorrow", isDirectory: true) }
    var currentExists: Bool { FileManager.default.fileExists(atPath: current.path) }

    func repository() -> TillTomorrowRepository {
        TillTomorrowRepository(environment: [:], bundleIdentifier: "com.firaskafri.tilltomorrow") { [root] in root }
    }

    func presentsWindow() -> Bool {
        TillTomorrowRepository.shouldPresentMainWindow(environment: [:], bundleIdentifier: "com.firaskafri.tilltomorrow") { root }
    }

    func contents(of directory: URL) throws -> [String: Data] {
        let urls = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        return try Dictionary(uniqueKeysWithValues: urls.map { ($0.lastPathComponent, try Data(contentsOf: $0)) })
    }

    func remove() { try? FileManager.default.removeItem(at: root) }
}
