import SwiftUI

/// Menu bar commands: refresh, undo and backups.
struct SwitchboardCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(after: .toolbar) {
            Button("Refresh Current Defaults") {
                Task { await model.refresh() }
            }
            .keyboardShortcut("r")
        }
        CommandMenu("Backups") {
            Button("Undo Last Change") {
                Task { await model.undoLastChange() }
            }
            .disabled(!model.canUndo)
            Button("Restore from Backup…") {
                Task { await model.chooseBackupToRestore() }
            }
            .disabled(model.isBusy)
            Divider()
            Button("Show Backups in Finder") { model.revealBackups() }
        }
    }
}
