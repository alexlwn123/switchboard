import Foundation
import Testing
@testable import SwitchboardCore

@Suite("BackupManager")
struct BackupManagerTests {
    let sample: [HandlerRecord] = [
        [HandlerKey.contentType: "public.json", HandlerKey.roleAll: "dev.zed.zed", HandlerKey.modificationDate: 5],
    ]

    @Test func savesAndLoadsHandlers() throws {
        let manager = BackupManager(directory: try makeTemporaryDirectory().appendingPathComponent("nested"))
        let url = try manager.save(sample, at: Date(timeIntervalSince1970: 1_000), reason: "before-apply")
        #expect(FileManager.default.fileExists(atPath: url.path))
        #expect(url.lastPathComponent.hasSuffix("before-apply.plist"))
        #expect(plistEqual(try manager.load(from: url), sample))
    }

    @Test func listsNewestFirst() throws {
        let manager = BackupManager(directory: try makeTemporaryDirectory())
        let older = try manager.save(sample, at: Date(timeIntervalSince1970: 1_000), reason: "before-apply")
        let newer = try manager.save(sample, at: Date(timeIntervalSince1970: 2_000), reason: "before-apply")
        #expect(try manager.list().map(\.lastPathComponent) == [newer.lastPathComponent, older.lastPathComponent])
    }

    @Test func listIsEmptyWhenNoBackupsExist() throws {
        let manager = BackupManager(directory: try makeTemporaryDirectory().appendingPathComponent("missing"))
        #expect(try manager.list().isEmpty)
    }

    @Test func doesNotOverwriteABackupFromTheSameMoment() throws {
        let manager = BackupManager(directory: try makeTemporaryDirectory())
        let date = Date(timeIntervalSince1970: 3_000)
        let first = try manager.save(sample, at: date, reason: "before-apply")
        let second = try manager.save([], at: date, reason: "before-apply")
        #expect(first != second)
        #expect(plistEqual(try manager.load(from: first), sample))
    }

    @Test func rejectsFilesThatAreNotBackups() throws {
        let directory = try makeTemporaryDirectory()
        let bogus = directory.appendingPathComponent("bogus.plist")
        try Data("<plist><string>nope</string></plist>".utf8).write(to: bogus)
        #expect(throws: BackupError.self) {
            try BackupManager(directory: directory).load(from: bogus)
        }
    }

    @Test func rejectsPlistsThatAreNotSwitchboardBackups() throws {
        let directory = try makeTemporaryDirectory()
        let foreign = directory.appendingPathComponent("foreign.plist")
        let payload: [String: Any] = ["LSHandlers": sample]
        try PropertyListSerialization.data(fromPropertyList: payload, format: .xml, options: 0).write(to: foreign)
        #expect(throws: BackupError.invalidBackup("foreign.plist")) {
            try BackupManager(directory: directory).load(from: foreign)
        }
    }

    @Test func rejectsBackupsWithEntriesThatAreNotDictionaries() throws {
        let directory = try makeTemporaryDirectory()
        let broken = directory.appendingPathComponent("broken.plist")
        let payload: [String: Any] = ["LSHandlers": ["not a dictionary"], "CreatedAt": Date(), "Reason": "before-apply"]
        try PropertyListSerialization.data(fromPropertyList: payload, format: .xml, options: 0).write(to: broken)
        #expect(throws: BackupError.self) {
            try BackupManager(directory: directory).load(from: broken)
        }
    }

    @Test func readsBackupMetadata() throws {
        let manager = BackupManager(directory: try makeTemporaryDirectory())
        let date = Date(timeIntervalSince1970: 1_234_567)
        let url = try manager.save(sample, at: date, reason: "before-apply")
        let info = try manager.info(for: url)
        #expect(info.createdAt == date)
        #expect(info.handlerCount == 1)
    }

    @Test func defaultDirectoryLivesInApplicationSupport() throws {
        let url = try BackupManager.defaultDirectory()
        #expect(url.path.contains("Application Support/Switchboard/Backups"))
    }
}

@Suite("PreferencesHandlerStore")
struct PreferencesHandlerStoreTests {
    /// CFPreferences accepts an absolute plist path as its domain, so these tests never touch real settings.
    func makeStore() throws -> PreferencesHandlerStore {
        PreferencesHandlerStore(domain: try makeTemporaryDirectory().appendingPathComponent("handlers.plist").path)
    }

    @Test func readsAnEmptyListWhenNothingIsStored() throws {
        #expect(try makeStore().readHandlers().isEmpty)
    }

    @Test func writesAndReadsBack() throws {
        let store = try makeStore()
        let handlers: [HandlerRecord] = [
            HandlerRecords.record(for: .extensionTag("rs"), bundleID: "dev.zed.zed", modificationDate: 9),
        ]
        try store.writeHandlers(handlers)
        #expect(plistEqual(try store.readHandlers(), handlers))
    }

    @Test func rejectsUnexpectedData() throws {
        let store = try makeStore()
        CFPreferencesSetAppValue("LSHandlers" as CFString, "not an array" as CFString, store.domain as CFString)
        CFPreferencesAppSynchronize(store.domain as CFString)
        #expect(throws: StoreError.self) {
            try store.readHandlers()
        }
    }

    @Test func defaultsToTheLaunchServicesDomain() {
        #expect(PreferencesHandlerStore().domain == "com.apple.LaunchServices/com.apple.launchservices.secure")
    }
}
