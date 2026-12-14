import Foundation
import SwitchboardCore

/// The change Undo would reverse.
enum LastChange {
    /// Undo reverts only the types this plan touched, using the backup taken before it.
    case applied(HandlerPlan, backupURL: URL)
    /// Undo puts back everything from the backup taken before the restore.
    case restored(safetyBackupURL: URL)
}

/// A plan waiting for the user to confirm it in the review sheet.
struct ReviewRequest: Identifiable {
    let id = UUID()
    let plan: HandlerPlan
    let app: AppInfo
}

/// The message strip above the bottom bar.
struct Banner: Identifiable, Equatable {
    enum Kind {
        case info, success, warning
    }

    let id = UUID()
    let kind: Kind
    let message: String
    let canUndo: Bool
}

struct AlertMessage: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

/// One line of the extension table.
struct ExtensionRow: Identifiable {
    let ext: String
    let isSelected: Bool
    let status: ExtensionStatus?
    let note: String?

    var id: String { ext }

    var kind: String {
        status?.typeDescription ?? "Not registered with macOS"
    }

    /// Matches the extension, its kind, or the app that opens it now.
    func matches(_ query: String) -> Bool {
        guard !query.isEmpty else { return true }
        let haystacks = [ext, kind, status?.currentApp?.name ?? ""]
        return haystacks.contains { $0.localizedCaseInsensitiveContains(query) }
    }
}
