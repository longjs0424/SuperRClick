import Darwin
import Foundation

public struct AppGroupContainer: Sendable {
    public var groupIdentifier: String?
    public var fallbackFolderName: String

    public init(groupIdentifier: String? = nil, fallbackFolderName: String = "SuperRClick") {
        self.groupIdentifier = groupIdentifier
        self.fallbackFolderName = fallbackFolderName
    }

    public func resolveDirectory(fileManager: FileManager = .default) throws -> URL {
        #if DEBUG
        // UI tests and local previews must never migrate or overwrite the user's configuration.
        if let path = ProcessInfo.processInfo.environment["SUPERRCLICK_TEST_STORAGE"], path.hasPrefix("/") {
            let directory = URL(fileURLWithPath: path, isDirectory: true)
            try ensureDirectoryExists(directory, fileManager: fileManager)
            return directory
        }
        #endif
        if let groupIdentifier,
           let containerURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: groupIdentifier) {
            // macOS can return a group URL for an ad-hoc build without granting
            // access to it. Existence alone must not select an unusable store.
            do {
                try ensureDirectoryExists(containerURL, fileManager: fileManager)
                try verifyWritable(containerURL, fileManager: fileManager)
                return containerURL
            } catch {
                NSLog("Super RClick: App Group unavailable, using per-user local storage: %@", error.localizedDescription)
            }
        }

        // Both sandboxed processes already have the /Users/ file entitlement.
        // Use the same private per-user directory, avoiding cross-user settings
        // and command queues in the old world-readable shared directory.
        let fallbackDirectory = URL(fileURLWithPath: "/Users/Shared")
            .appendingPathComponent("\(fallbackFolderName)-\(getuid())", isDirectory: true)
        try fileManager.createDirectory(at: fallbackDirectory, withIntermediateDirectories: true,
                                        attributes: [.posixPermissions: 0o700])
        let attributes = try fileManager.attributesOfItem(atPath: fallbackDirectory.path)
        guard attributes[.type] as? FileAttributeType == .typeDirectory,
              (attributes[.ownerAccountID] as? NSNumber)?.uint32Value == getuid(),
              ((attributes[.posixPermissions] as? NSNumber)?.intValue ?? 0o777) & 0o077 == 0 else {
            throw CocoaError(.fileWriteNoPermission)
        }
        try verifyWritable(fallbackDirectory, fileManager: fileManager)
        return fallbackDirectory
    }

    public func makePersistenceController(fileManager: FileManager = .default) throws -> PersistenceController {
        let directory = try resolveDirectory(fileManager: fileManager)
        return PersistenceController(storageDirectory: directory, fileManager: fileManager)
    }

    public func makeExternalCommandCenter(fileManager _: FileManager = .default) -> ExternalCommandCenter {
        ExternalCommandCenter(container: self)
    }

    private func ensureDirectoryExists(_ directory: URL, fileManager: FileManager) throws {
        if fileManager.fileExists(atPath: directory.path, isDirectory: nil) {
            return
        }

        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
    }

    private func verifyWritable(_ directory: URL, fileManager: FileManager) throws {
        let probe = directory.appendingPathComponent(".write-probe-\(UUID().uuidString)")
        defer { try? fileManager.removeItem(at: probe) }
        try Data().write(to: probe, options: .withoutOverwriting)
    }
}
