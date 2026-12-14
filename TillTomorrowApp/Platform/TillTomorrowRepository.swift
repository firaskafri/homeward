import Darwin
import Foundation
import TillTomorrowCore

actor TillTomorrowRepository {
    private let directoryProvider: @Sendable () throws -> URL
    private var resolvedDirectory: URL?
    private var configurationFiles: AtomicFileStore<TillTomorrowConfiguration>?
    private var notesFiles: AtomicFileStore<NotesDocument>?

    init(
        environment: [String: String],
        bundleIdentifier: String? = Bundle.main.bundleIdentifier,
        applicationSupport: @escaping @Sendable () throws -> URL = applicationSupportURL
    ) {
        directoryProvider = {
            let location = try Self.location(
                environment: environment, bundleIdentifier: bundleIdentifier,
                applicationSupport: applicationSupport
            )
            return try location.prepareForUse()
        }
    }

    init(directoryURL: URL) {
        directoryProvider = { directoryURL }
    }

    init(
        directoryProvider: @escaping @Sendable () throws -> URL
    ) {
        self.directoryProvider = directoryProvider
    }

    nonisolated private static func applicationSupportURL() throws -> URL {
        try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: false
        )
    }

    nonisolated private static func location(
        environment: [String: String], bundleIdentifier: String?,
        applicationSupport: () throws -> URL
    ) throws -> RepositoryLocation {
        if let path = environment["TILL_TOMORROW_STORAGE_DIRECTORY"] {
            guard path.hasPrefix("/"), !path.utf8.contains(0) else {
                throw CocoaError(.fileReadInvalidFileName)
            }
            // An explicit directory is a standalone store, never a migration root.
            return .explicit(URL(fileURLWithPath: path, isDirectory: true))
        }
        guard TillTomorrowRuntime.usesProductionIdentity(
            environment: environment, bundleIdentifier: bundleIdentifier
        ) else {
            throw CocoaError(.fileReadNoPermission)
        }
        return try .applicationSupport(applicationSupport())
    }

    nonisolated static func shouldPresentMainWindow(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        bundleIdentifier: String? = Bundle.main.bundleIdentifier,
        applicationSupport: () throws -> URL = applicationSupportURL
    ) -> Bool {
        guard let location = try? location(
            environment: environment, bundleIdentifier: bundleIdentifier,
            applicationSupport: applicationSupport
        ) else {
            return true
        }
        // Read only the current domain. Pending or failed imports get visible startup.
        return shouldPresentMainWindow(data: try? location.configurationData())
    }

    nonisolated static func shouldPresentMainWindow(
        directoryURL: URL
    ) -> Bool {
        shouldPresentMainWindow(data: try? RepositoryFiles.configurationData(in: directoryURL))
    }

    nonisolated private static func shouldPresentMainWindow(data: Data?) -> Bool {
        guard let data,
              let configuration = try? JSONDecoder().decode(TillTomorrowConfiguration.self, from: data) else {
            return true
        }
        return !configuration.completedOnboarding
    }

    func loadConfiguration() async throws -> TillTomorrowConfiguration? {
        let configurationStore = try configurationStore(.primary)
        guard let configuration = try await configurationStore.load() else {
            return nil
        }
        try configuration.validate()
        return configuration
    }

    @discardableResult
    func saveConfiguration(
        _ configuration: TillTomorrowConfiguration
    ) async throws -> TillTomorrowConfiguration {
        let configurationStore = try configurationStore(.both)
        let validated = configuration
        try validated.validate()
        try await configurationStore.save(validated)
        return validated
    }

    @discardableResult
    func replaceConfigurationDuringRecovery(
        _ configuration: TillTomorrowConfiguration
    ) async throws -> TillTomorrowConfiguration {
        let configurationStore = try configurationStore(.primary)
        let validated = configuration
        try validated.validate()
        try await configurationStore.replaceDuringRecovery(validated)
        return validated
    }

    func configurationRecoveryCandidate() async throws -> TillTomorrowConfiguration? {
        let configurationStore = try configurationStore(.previous)
        guard let configuration = try await configurationStore
            .loadRecoveryCandidate() else {
            return nil
        }
        try configuration.validate()
        return configuration
    }

    func loadNotes() async throws -> NotesDocument {
        let notesStore = try notesStore(.primary)
        let notes = try await notesStore.load() ?? NotesDocument()
        try notes.validate()
        return notes
    }

    @discardableResult
    func saveNotes(_ notes: NotesDocument) async throws -> NotesDocument {
        let notesStore = try notesStore(.both)
        let validated = notes
        try validated.validate()
        try await notesStore.save(validated)
        return validated
    }

    @discardableResult
    func replaceNotesDuringRecovery(
        _ notes: NotesDocument
    ) async throws -> NotesDocument {
        let notesStore = try notesStore(.primary)
        let validated = notes
        try validated.validate()
        try await notesStore.replaceDuringRecovery(validated)
        return validated
    }

    func notesRecoveryCandidate() async throws -> NotesDocument? {
        let notesStore = try notesStore(.previous)
        guard let notes = try await notesStore.loadRecoveryCandidate() else {
            return nil
        }
        try notes.validate()
        return notes
    }

    func resetNotes() async throws {
        let notesStore = try notesStore(.both)
        try await notesStore.delete()
    }

    private enum Access { case primary, previous, both }

    private func checkedURL(_ name: String, for access: Access) throws -> URL {
        let directory = try resolvedDirectory ?? directoryProvider()
        var names: [String] = []
        if access != .previous { names.append(name) }
        if access != .primary { names.append(name + ".previous") }
        try RepositoryFiles.check(names, in: directory)
        resolvedDirectory = directory
        return directory.appendingPathComponent(name)
    }

    private func configurationStore(_ access: Access) throws -> AtomicFileStore<TillTomorrowConfiguration> {
        let url = try checkedURL(RepositoryFiles.configuration, for: access)
        if let configurationFiles { return configurationFiles }
        let store = AtomicFileStore<TillTomorrowConfiguration>(fileURL: url)
        configurationFiles = store
        return store
    }

    private func notesStore(_ access: Access) throws -> AtomicFileStore<NotesDocument> {
        let url = try checkedURL(RepositoryFiles.notes, for: access)
        if let notesFiles { return notesFiles }
        let store = AtomicFileStore<NotesDocument>(fileURL: url)
        notesFiles = store
        return store
    }
}

private enum RepositoryLocation: Sendable {
    case explicit(URL)
    case applicationSupport(URL)

    nonisolated var directoryURL: URL {
        switch self {
        case let .explicit(url): url
        case let .applicationSupport(root): root.appendingPathComponent(RepositoryFiles.current)
        }
    }

    nonisolated func prepareForUse() throws -> URL {
        if case let .applicationSupport(root) = self {
            try RepositoryFiles.importIfNeeded(in: root)
        }
        return directoryURL
    }

    nonisolated func configurationData() throws -> Data? {
        switch self {
        case let .explicit(url): try RepositoryFiles.configurationData(in: url)
        case let .applicationSupport(root): try RepositoryFiles.currentConfigurationData(in: root)
        }
    }
}

/// Both app domains are direct children of Application Support. Pin the parent and
/// child directories during import, and never follow links to the documents.
private enum RepositoryFiles {
    nonisolated static let current = "TillTomorrow"
    nonisolated private static let legacy = "Homeward"
    nonisolated static let configuration = "configuration.json"
    nonisolated static let notes = "notes.json"
    nonisolated private static let documents = [configuration, notes, configuration + ".previous", notes + ".previous"]
    nonisolated private static let directoryFlags = O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC

    nonisolated static func configurationData(in url: URL) throws -> Data? {
        guard let directory = try directory(at: url) else { return nil }
        defer { close(directory) }
        return try configurationData(directory: directory)
    }

    nonisolated static func currentConfigurationData(in root: URL) throws -> Data? {
        guard let parent = try directory(at: root) else { return nil }
        defer { close(parent) }
        guard let directory = try optionalFD(openat(parent, current, directoryFlags)) else { return nil }
        defer { close(directory) }
        return try configurationData(directory: directory)
    }

    nonisolated private static func configurationData(directory: Int32) throws -> Data? {
        guard let fd = try document(configuration, in: directory) else { return nil }
        let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        return try file.readToEnd()
    }

    // AtomicFileStore uses URLs for subsequent reads/writes. Refuse to hand it a
    // linked domain/document (including a dangling link) or a special file.
    nonisolated static func check(_ names: [String], in url: URL) throws {
        guard let directory = try directory(at: url) else { return }
        defer { close(directory) }
        for name in names {
            if let fd = try document(name, in: directory) { close(fd) }
        }
    }

    nonisolated static func importIfNeeded(in root: URL) throws {
        // No Application Support directory implies no legacy data; don't create it on read.
        guard let parent = try directory(at: root) else { return }
        defer { close(parent) }
        if let existing = try optionalFD(openat(parent, current, directoryFlags)) {
            close(existing)
            return // An existing directory wins in its entirety, even when empty.
        }
        guard let source = try optionalFD(openat(parent, legacy, directoryFlags)) else { return }
        defer { close(source) }

        // Never copy unrelated files, staged writes, or quarantines. Recovery needs
        // the *original* bytes, including a damaged primary and its .previous backup.
        let stageName = ".TillTomorrow-import-\(UUID().uuidString)"
        guard mkdirat(parent, stageName, 0o700) == 0 else { throw posixError() }
        let stage = openat(parent, stageName, directoryFlags)
        guard stage >= 0 else {
            let error = posixError()
            unlinkat(parent, stageName, AT_REMOVEDIR)
            throw error
        }
        var published = false
        defer {
            if !published {
                // Only our private, unpublished staging files; never either domain.
                for name in documents { unlinkat(stage, name, 0) }
                unlinkat(parent, stageName, AT_REMOVEDIR)
            }
            close(stage)
        }
        var copied = false
        for name in documents {
            guard let input = try document(name, in: source) else { continue }
            defer { close(input) }
            let output = openat(stage, name, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC, 0o600)
            guard output >= 0 else { throw posixError() }
            defer { close(output) }
            guard fcopyfile(input, output, nil, copyfile_flags_t(COPYFILE_DATA)) == 0,
                  fsync(output) == 0 else { throw posixError() }
            copied = true
        }
        guard copied else { return }
        // Ordinary rename can replace an empty destination; RENAME_EXCL cannot.
        // Crash before publish: a private orphan is ignored. After: the whole
        // directory exists and a subsequent launch will not replay the import.
        guard renameatx_np(parent, stageName, parent, current, UInt32(RENAME_EXCL)) == 0 else {
            throw posixError()
        }
        published = true
    }

    nonisolated private static func directory(at url: URL) throws -> Int32? {
        // A URL marked as a directory can contain a trailing slash, which would
        // defeat O_NOFOLLOW on the final component if passed directly to open.
        var path = url.path
        while path.count > 1, path.hasSuffix("/") { path.removeLast() }
        return try optionalFD(open(path, directoryFlags))
    }

    nonisolated private static func document(_ name: String, in directory: Int32) throws -> Int32? {
        // O_NONBLOCK prevents a FIFO masquerading as a JSON file from hanging startup.
        guard let fd = try optionalFD(openat(directory, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)) else {
            return nil
        }
        var info = stat()
        guard fstat(fd, &info) == 0 else {
            let error = posixError()
            close(fd)
            throw error
        }
        guard (info.st_mode & S_IFMT) == S_IFREG, info.st_nlink == 1 else {
            close(fd)
            throw CocoaError(.fileReadUnknown)
        }
        return fd
    }

    nonisolated private static func optionalFD(_ fd: Int32) throws -> Int32? {
        if fd >= 0 { return fd }
        if errno == ENOENT { return nil }
        throw posixError()
    }

    nonisolated private static func posixError() -> NSError {
        NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
    }
}
