import Foundation

public struct ApplyOutcome: Equatable, Sendable {
    /// The backup taken just before this change.
    public let backupURL: URL
    public let handlerCount: Int
    /// Set when the settings were saved but `lsd` couldn't be restarted.
    public let restartError: String?
}

public enum ApplyError: Error, Equatable, LocalizedError {
    case readFailed(String)
    case backupUnreadable(String)
    case backupFailed(String)
    case writeFailed(String)

    public var errorDescription: String? {
        switch self {
        case .readFailed(let reason):
            "Couldn't read the current default-app settings. \(reason)"
        case .backupUnreadable(let reason):
            "Couldn't read that backup, so nothing was changed. \(reason)"
        case .backupFailed(let reason):
            "Couldn't save a backup, so nothing was changed. \(reason)"
        case .writeFailed(let reason):
            "Couldn't save the new default-app settings. \(reason)"
        }
    }
}

/// Applies changes safely: back up, merge, write, then restart `lsd`.
/// Nothing is written unless the backup succeeded.
public struct HandlerApplier: Sendable {
    let store: any HandlerStore
    let backups: BackupManager
    let restarter: any ServiceRestarting
    let now: @Sendable () -> Date

    public init(store: any HandlerStore, backups: BackupManager, restarter: any ServiceRestarting, now: @escaping @Sendable () -> Date) {
        self.store = store
        self.backups = backups
        self.restarter = restarter
        self.now = now
    }

    public func apply(_ plan: HandlerPlan) throws -> ApplyOutcome {
        let date = now()
        let current = try readCurrent()
        let backupURL = try backUp(current, at: date, reason: "before-apply")
        let updated = HandlerRecords.merging(
            existing: current,
            plan: plan,
            modificationDate: Int(date.timeIntervalSinceReferenceDate)
        )
        return try commit(updated, backupURL: backupURL)
    }

    /// Undoes one plan using the backup taken before it. Changes made since to other types are kept.
    public func revert(_ plan: HandlerPlan, using backupURL: URL) throws -> ApplyOutcome {
        let saved = try loadBackup(backupURL)
        let current = try readCurrent()
        let safetyURL = try backUp(current, at: now(), reason: "before-undo")
        return try commit(HandlerRecords.reverting(current: current, backup: saved, plan: plan), backupURL: safetyURL)
    }

    /// Replaces every handler with a backup's. The current settings are backed up first.
    public func restore(from backupURL: URL) throws -> ApplyOutcome {
        let saved = try loadBackup(backupURL)
        let current = try readCurrent()
        let safetyURL = try backUp(current, at: now(), reason: "before-restore")
        return try commit(saved, backupURL: safetyURL)
    }

    private func readCurrent() throws -> [HandlerRecord] {
        do {
            return try store.readHandlers()
        } catch {
            throw ApplyError.readFailed(error.localizedDescription)
        }
    }

    private func loadBackup(_ url: URL) throws -> [HandlerRecord] {
        do {
            return try backups.load(from: url)
        } catch {
            throw ApplyError.backupUnreadable(error.localizedDescription)
        }
    }

    private func backUp(_ handlers: [HandlerRecord], at date: Date, reason: String) throws -> URL {
        do {
            return try backups.save(handlers, at: date, reason: reason)
        } catch {
            throw ApplyError.backupFailed(error.localizedDescription)
        }
    }

    private func commit(_ handlers: [HandlerRecord], backupURL: URL) throws -> ApplyOutcome {
        do {
            try store.writeHandlers(handlers)
        } catch {
            throw ApplyError.writeFailed(error.localizedDescription)
        }
        return ApplyOutcome(backupURL: backupURL, handlerCount: handlers.count, restartError: restartFailure())
    }

    private func restartFailure() -> String? {
        do {
            try restarter.restart()
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}
