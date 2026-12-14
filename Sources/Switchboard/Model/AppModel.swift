import AppKit
import Observation
import SwitchboardCore

/// UI state: what's selected, which app to use, what opens each extension now, and what Undo reverses.
@MainActor
@Observable
final class AppModel {
    /// How long to give the restarted `lsd` before checking the result.
    static let settleDelay = Duration.seconds(1.5)

    private(set) var selection = SelectionState()
    var focusedCategoryID: FileCategory.ID? = Catalog.categories.first?.id
    var filterText = ""
    private(set) var statuses: [String: ExtensionStatus] = [:]
    private(set) var isScanning = false
    private(set) var isBusy = false
    private(set) var targetApp: AppInfo?
    private(set) var lastChange: LastChange?
    var review: ReviewRequest?
    var banner: Banner?
    var alert: AlertMessage?

    @ObservationIgnored private let resolver: any TypeResolving
    @ObservationIgnored private let scanner: DefaultAppScanner
    @ObservationIgnored private let makeApplier: () throws -> HandlerApplier
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var verifyTask: Task<Void, Never>?

    init(
        resolver: any TypeResolving = SystemTypeResolver(),
        scanner: DefaultAppScanner = DefaultAppScanner(),
        makeApplier: @escaping () throws -> HandlerApplier = AppModel.liveApplier
    ) {
        self.resolver = resolver
        self.scanner = scanner
        self.makeApplier = makeApplier
    }

    nonisolated static func liveApplier() throws -> HandlerApplier {
        HandlerApplier(
            store: PreferencesHandlerStore(),
            backups: BackupManager(directory: try BackupManager.defaultDirectory()),
            restarter: LaunchServicesRestarter(),
            now: { Date() }
        )
    }

    // MARK: Selection

    var focusedCategory: FileCategory? {
        Catalog.categories.first { $0.id == focusedCategoryID }
    }

    func rows(for category: FileCategory) -> [ExtensionRow] {
        let query = filterText.trimmingCharacters(in: .whitespaces)
        return category.extensions
            .map { ext in
                ExtensionRow(ext: ext, isSelected: selection.contains(ext), status: statuses[ext], note: Catalog.notes[ext])
            }
            .filter { $0.matches(query) }
    }

    func checkState(for category: FileCategory) -> CheckState {
        selection.checkState(for: category.extensions)
    }

    func selectedCount(in category: FileCategory) -> Int {
        selection.selectedCount(in: category.extensions)
    }

    var selectedCategoryCount: Int {
        Catalog.categories.filter { selectedCount(in: $0) > 0 }.count
    }

    func toggle(_ ext: String) {
        selection = selection.toggling(ext)
    }

    func setAll(_ extensions: [String], to isOn: Bool) {
        selection = selection.setting(extensions, to: isOn)
    }

    func toggleCategory(_ category: FileCategory) {
        setAll(category.extensions, to: checkState(for: category) != .on)
    }

    func clearSelection() {
        selection = SelectionState()
    }

    // MARK: Target app

    /// Apps that can open the selection (or the focused category when nothing is selected).
    var suggestedApps: [AppInfo] {
        let extensions = selection.isEmpty ? (focusedCategory?.extensions ?? []) : Array(selection.selected)
        return AppRanking.rank(extensions.compactMap { statuses[$0]?.candidates }, limit: 15)
    }

    func chooseTarget(_ app: AppInfo) {
        targetApp = app
    }

    func chooseTarget(at url: URL) {
        guard let app = AppInfo(url: url) else {
            alert = AlertMessage(title: "That isn't an app", message: "Choose an application bundle, such as one in /Applications.")
            return
        }
        targetApp = app
    }

    // MARK: Scanning

    /// Re-reads what opens every catalog extension, off the main thread.
    /// Calls queue up behind a scan already running, so each caller sees fresh results.
    func refresh() async {
        let previous = scanTask
        let task = Task {
            await previous?.value
            await scanNow()
        }
        scanTask = task
        await task.value
    }

    private func scanNow() async {
        isScanning = true
        let scanner = self.scanner
        let extensions = Catalog.allExtensions
        statuses = await Task.detached(priority: .userInitiated) {
            scanner.scan(extensions)
        }.value
        isScanning = false
    }

    // MARK: Changes

    var canUndo: Bool {
        lastChange != nil && !isBusy
    }

    func reviewChanges() {
        guard let app = targetApp else { return }
        do {
            let plan = try HandlerPlanner.plan(extensions: Array(selection.selected), bundleID: app.bundleID, resolver: resolver)
            review = ReviewRequest(plan: plan, app: app)
        } catch {
            alert = AlertMessage(title: "Can't prepare the change", message: error.localizedDescription)
        }
    }

    func confirm(_ request: ReviewRequest) async {
        review = nil
        guard let outcome = await perform("Couldn't change default apps", { try $0.apply(request.plan) }) else { return }
        lastChange = .applied(request.plan, backupURL: outcome.backupURL)

        if let restartError = outcome.restartError {
            banner = Banner(kind: .warning, message: Self.notPickedUp(restartError), canUndo: true)
            return
        }
        banner = Banner(kind: .info, message: "Saved. Checking what opens each file type now…", canUndo: true)
        verifyTask?.cancel()
        verifyTask = Task { await verify(request) }
    }

    /// Reverses the last apply (only the types it touched) or the last full restore.
    func undoLastChange() async {
        guard let change = lastChange else { return }
        verifyTask?.cancel()
        let outcome: ApplyOutcome?
        switch change {
        case .applied(let plan, let backupURL):
            outcome = await perform("Couldn't undo", { try $0.revert(plan, using: backupURL) })
        case .restored(let safetyBackupURL):
            outcome = await perform("Couldn't undo", { try $0.restore(from: safetyBackupURL) })
        }
        guard let outcome else { return }
        lastChange = nil
        finish(outcome, success: "Undone. The previous default apps are back.", canUndo: false)
    }

    func chooseBackupToRestore() async {
        let directory: URL
        do {
            directory = try BackupManager.defaultDirectory()
        } catch {
            alert = AlertMessage(title: "Can't open the backups folder", message: error.localizedDescription)
            return
        }
        guard let url = Panels.chooseBackup(in: directory), confirmRestore(url) else { return }
        verifyTask?.cancel()
        guard let outcome = await perform("Couldn't restore the backup", { try $0.restore(from: url) }) else { return }
        lastChange = .restored(safetyBackupURL: outcome.backupURL)
        finish(outcome, success: "Restored the default apps from that backup.", canUndo: true)
    }

    func revealBackups() {
        do {
            let directory = try BackupManager.defaultDirectory()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            NSWorkspace.shared.open(directory)
        } catch {
            alert = AlertMessage(title: "Can't open the backups folder", message: error.localizedDescription)
        }
    }

    // MARK: Private

    private func confirmRestore(_ url: URL) -> Bool {
        do {
            let info = try BackupManager(directory: url.deletingLastPathComponent()).info(for: url)
            let saved = info.createdAt.formatted(date: .abbreviated, time: .shortened)
            return Panels.confirm(
                title: "Replace all your default-app settings?",
                message: "This puts back the \(info.handlerCount) entries saved on \(saved). Your current settings are backed up first, so you can undo this.",
                confirmTitle: "Restore"
            )
        } catch {
            alert = AlertMessage(title: "That file isn't a Switchboard backup", message: error.localizedDescription)
            return false
        }
    }

    private func verify(_ request: ReviewRequest) async {
        try? await Task.sleep(for: Self.settleDelay)
        guard !Task.isCancelled else { return }
        await refresh()
        guard !Task.isCancelled else { return }

        let total = request.plan.extensions.count
        let stale = request.plan.extensions.filter { !request.app.isSameApp(as: statuses[$0]?.currentApp) }
        banner = stale.isEmpty
            ? Banner(kind: .success, message: "\(total) file types now open with \(request.app.name).", canUndo: true)
            : Banner(
                kind: .warning,
                message: "\(stale.count) of \(total) file types still show their old app here (\(Self.preview(stale))). If they still open in the old app, log out and back in.",
                canUndo: true
            )
    }

    private func finish(_ outcome: ApplyOutcome, success: String, canUndo: Bool) {
        banner = outcome.restartError.map { Banner(kind: .warning, message: Self.notPickedUp($0), canUndo: canUndo) }
            ?? Banner(kind: .success, message: success, canUndo: canUndo)
        Task {
            try? await Task.sleep(for: Self.settleDelay)
            await refresh()
        }
    }

    /// Runs the applier off the main thread. Only one change runs at a time.
    private func perform(_ title: String, _ action: @escaping @Sendable (HandlerApplier) throws -> ApplyOutcome) async -> ApplyOutcome? {
        guard !isBusy else { return nil }
        isBusy = true
        defer { isBusy = false }
        do {
            let applier = try makeApplier()
            return try await Task.detached(priority: .userInitiated) { try action(applier) }.value
        } catch {
            alert = AlertMessage(title: title, message: error.localizedDescription)
            return nil
        }
    }

    private static func notPickedUp(_ reason: String) -> String {
        "Saved, but macOS hasn't picked up the change yet (\(reason)). Log out and back in to finish."
    }

    private static func preview(_ extensions: [String]) -> String {
        let shown = extensions.prefix(4).map { ".\($0)" }.joined(separator: ", ")
        return extensions.count > 4 ? "\(shown) …" : shown
    }
}
