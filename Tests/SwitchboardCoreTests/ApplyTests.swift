import Foundation
import Testing
@testable import SwitchboardCore

@Suite("HandlerApplier")
struct HandlerApplierTests {
    let original: [HandlerRecord] = [
        [HandlerKey.contentType: "public.python-script", HandlerKey.roleAll: "com.sublimetext.4"],
        [HandlerKey.contentType: "public.png", HandlerKey.roleAll: "com.apple.preview"],
    ]
    let fixedDate = Date(timeIntervalSinceReferenceDate: 800_000_000)

    func makePlan() throws -> HandlerPlan {
        try HandlerPlanner.plan(
            extensions: ["py"],
            bundleID: "dev.zed.Zed",
            resolver: FakeResolver(["py": .declared("public.python-script", ["py"])])
        )
    }

    func makeApplier(store: FakeStore, restarter: FakeRestarter, backups: BackupManager) -> HandlerApplier {
        let date = fixedDate
        return HandlerApplier(store: store, backups: backups, restarter: restarter, now: { date })
    }

    @Test func backsUpWritesAndRestarts() throws {
        let store = FakeStore(handlers: original)
        let restarter = FakeRestarter()
        let backups = BackupManager(directory: try makeTemporaryDirectory())
        let outcome = try makeApplier(store: store, restarter: restarter, backups: backups).apply(try makePlan())

        #expect(plistEqual(try backups.load(from: outcome.backupURL), original))
        let expected = HandlerRecords.merging(existing: original, plan: try makePlan(), modificationDate: 800_000_000)
        #expect(plistEqual(store.handlers, expected))
        #expect(restarter.restartCount == 1)
        #expect(outcome.restartError == nil)
        #expect(outcome.handlerCount == expected.count)
    }

    @Test func reportsButDoesNotThrowWhenRestartFails() throws {
        let store = FakeStore(handlers: original)
        let restarter = FakeRestarter(error: SampleError(message: "lsd not running"))
        let backups = BackupManager(directory: try makeTemporaryDirectory())
        let outcome = try makeApplier(store: store, restarter: restarter, backups: backups).apply(try makePlan())

        #expect(store.writeCount == 1)
        #expect(outcome.restartError == "lsd not running")
    }

    @Test func doesNotRestartWhenTheWriteFails() throws {
        let store = FakeStore(handlers: original, failWrites: true)
        let restarter = FakeRestarter()
        let backups = BackupManager(directory: try makeTemporaryDirectory())

        #expect(throws: ApplyError.self) {
            try makeApplier(store: store, restarter: restarter, backups: backups).apply(try makePlan())
        }
        #expect(restarter.restartCount == 0)
        #expect(try backups.list().count == 1)
    }

    @Test func doesNotWriteWhenTheBackupFails() throws {
        let blocker = try makeTemporaryDirectory().appendingPathComponent("file")
        try Data("x".utf8).write(to: blocker)
        let store = FakeStore(handlers: original)
        let restarter = FakeRestarter()
        let backups = BackupManager(directory: blocker.appendingPathComponent("Backups"))

        #expect(throws: ApplyError.self) {
            try makeApplier(store: store, restarter: restarter, backups: backups).apply(try makePlan())
        }
        #expect(store.writeCount == 0)
        #expect(restarter.restartCount == 0)
    }

    @Test func restoreWritesTheBackupAndSavesTheCurrentStateFirst() throws {
        let saved: [HandlerRecord] = [[HandlerKey.contentType: "public.json", HandlerKey.roleAll: "com.apple.textedit"]]
        let backups = BackupManager(directory: try makeTemporaryDirectory())
        let backupURL = try backups.save(saved, at: Date(timeIntervalSince1970: 1), reason: "before-apply")
        let store = FakeStore(handlers: original)
        let restarter = FakeRestarter()

        let outcome = try makeApplier(store: store, restarter: restarter, backups: backups).restore(from: backupURL)

        #expect(plistEqual(store.handlers, saved))
        #expect(plistEqual(try backups.load(from: outcome.backupURL), original))
        #expect(outcome.backupURL.lastPathComponent.contains("before-restore"))
        #expect(restarter.restartCount == 1)
    }

    @Test func restoreRejectsAnUnreadableBackup() throws {
        let backups = BackupManager(directory: try makeTemporaryDirectory())
        let store = FakeStore(handlers: original)
        let missing = backups.directory.appendingPathComponent("missing.plist")

        #expect(throws: ApplyError.self) {
            try makeApplier(store: store, restarter: FakeRestarter(), backups: backups).restore(from: missing)
        }
        #expect(store.writeCount == 0)
    }

    @Test func revertUndoesThePlanButKeepsLaterUnrelatedChanges() throws {
        let store = FakeStore(handlers: original)
        let restarter = FakeRestarter()
        let backups = BackupManager(directory: try makeTemporaryDirectory())
        let applier = makeApplier(store: store, restarter: restarter, backups: backups)
        let plan = try makePlan()
        let applied = try applier.apply(plan)

        let laterChange: HandlerRecord = [HandlerKey.contentType: "public.png", HandlerKey.roleAll: "com.pixelmatorteam.pixelmator.x"]
        store.replaceExternally(store.handlers.filter { $0[HandlerKey.contentType] as? String != "public.png" } + [laterChange])

        let undone = try applier.revert(plan, using: applied.backupURL)

        let python = store.handlers.first { $0[HandlerKey.contentType] as? String == "public.python-script" }
        #expect(python?[HandlerKey.roleAll] as? String == "com.sublimetext.4")
        #expect(!store.handlers.contains { $0[HandlerKey.contentTag] as? String == "py" })
        #expect(store.handlers.contains { ($0 as NSDictionary).isEqual(to: laterChange) })
        #expect(undone.backupURL.lastPathComponent.contains("before-undo"))
        #expect(restarter.restartCount == 2)
    }

    @Test func revertRejectsAnUnreadableBackup() throws {
        let backups = BackupManager(directory: try makeTemporaryDirectory())
        let store = FakeStore(handlers: original)
        let missing = backups.directory.appendingPathComponent("missing.plist")

        #expect(throws: ApplyError.self) {
            try makeApplier(store: store, restarter: FakeRestarter(), backups: backups).revert(try makePlan(), using: missing)
        }
        #expect(store.writeCount == 0)
    }

    @Test func errorsDescribeThemselves() {
        let errors: [ApplyError] = [.readFailed("a"), .backupUnreadable("b"), .backupFailed("c"), .writeFailed("d")]
        for error in errors {
            #expect(error.errorDescription?.isEmpty == false)
        }
    }
}

@Suite("LaunchServicesRestarter")
struct LaunchServicesRestarterTests {
    @Test func restartsOnlyTheCurrentUsersLsd() throws {
        let runner = FakeRunner(result: CommandResult(status: 0, output: ""))
        try LaunchServicesRestarter(runner: runner, userName: "someone").restart()
        #expect(runner.recorder.calls == [["/usr/bin/killall", "-u", "someone", "lsd"]])
    }

    @Test func throwsWithTheCommandOutputOnFailure() {
        let runner = FakeRunner(result: CommandResult(status: 1, output: "No matching processes\n"))
        #expect(throws: RestartError.commandFailed(status: 1, output: "No matching processes")) {
            try LaunchServicesRestarter(runner: runner, userName: "someone").restart()
        }
    }
}

@Suite("ProcessRunner")
struct ProcessRunnerTests {
    @Test func capturesStatusAndOutput() throws {
        let result = try ProcessRunner().run("/bin/echo", arguments: ["hello"])
        #expect(result == CommandResult(status: 0, output: "hello\n"))
    }

    @Test func reportsNonZeroExitStatus() throws {
        #expect(try ProcessRunner().run("/usr/bin/false", arguments: []).status != 0)
    }

    @Test func throwsForAMissingExecutable() {
        #expect(throws: (any Error).self) {
            try ProcessRunner().run("/nonexistent/tool", arguments: [])
        }
    }
}
