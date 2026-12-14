import Foundation

public enum BackupError: Error, Equatable, LocalizedError {
    case invalidBackup(String)

    public var errorDescription: String? {
        switch self {
        case .invalidBackup(let name):
            "“\(name)” isn't a Switchboard backup."
        }
    }
}

public struct BackupInfo: Equatable, Sendable {
    public let createdAt: Date
    public let reason: String
    public let handlerCount: Int
}

/// Saves copies of the `LSHandlers` array as XML plists, one file per change.
public struct BackupManager: Sendable {
    static let handlersKey = "LSHandlers"
    static let createdKey = "CreatedAt"
    static let reasonKey = "Reason"

    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    /// `~/Library/Application Support/Switchboard/Backups`
    public static func defaultDirectory() throws -> URL {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return support.appendingPathComponent("Switchboard/Backups", isDirectory: true)
    }

    /// Writes a new backup file and returns its URL. Never overwrites an existing backup.
    public func save(_ handlers: [HandlerRecord], at date: Date, reason: String) throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let payload: [String: Any] = [
            Self.handlersKey: handlers,
            Self.createdKey: date,
            Self.reasonKey: reason,
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: payload, format: .xml, options: 0)
        let url = freeURL(for: date, reason: reason)
        try data.write(to: url, options: .withoutOverwriting)
        return url
    }

    public func load(from url: URL) throws -> [HandlerRecord] {
        try read(url).handlers
    }

    public func info(for url: URL) throws -> BackupInfo {
        let backup = try read(url)
        return BackupInfo(createdAt: backup.createdAt, reason: backup.reason, handlerCount: backup.handlers.count)
    }

    /// Accepts only files Switchboard wrote: they carry a date and a reason next to the handler list.
    private func read(_ url: URL) throws -> (handlers: [HandlerRecord], createdAt: Date, reason: String) {
        let data = try Data(contentsOf: url)
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        guard
            let payload = plist as? [String: Any],
            let handlers = payload[Self.handlersKey] as? [HandlerRecord],
            let createdAt = payload[Self.createdKey] as? Date,
            let reason = payload[Self.reasonKey] as? String
        else {
            throw BackupError.invalidBackup(url.lastPathComponent)
        }
        return (handlers, createdAt, reason)
    }

    /// Backup files, newest first.
    public func list() throws -> [URL] {
        guard FileManager.default.fileExists(atPath: directory.path) else {
            return []
        }
        return try FileManager.default
            .contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "plist" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    private func freeURL(for date: Date, reason: String) -> URL {
        let base = "LSHandlers-\(Self.timestamp(date))-\(reason)"
        let candidates = [base] + (2...99).map { "\(base)-\($0)" }
        let free = candidates.first { name in
            !FileManager.default.fileExists(atPath: directory.appendingPathComponent("\(name).plist").path)
        }
        return directory.appendingPathComponent("\(free ?? "\(base)-\(UUID().uuidString)").plist")
    }

    /// Sortable UTC timestamp, e.g. `20261214-125124-123`.
    static func timestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd-HHmmss-SSS"
        return formatter.string(from: date)
    }
}
