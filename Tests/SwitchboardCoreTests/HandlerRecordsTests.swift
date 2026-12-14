import Foundation
import Testing
@testable import SwitchboardCore

@Suite("HandlerRecords")
struct HandlerRecordsTests {
    @Test func contentTypeRecordHasLaunchServicesShape() {
        let record = HandlerRecords.record(for: .contentType("public.json"), bundleID: "dev.zed.zed", modificationDate: 42)
        #expect(record[HandlerKey.contentType] as? String == "public.json")
        #expect(record[HandlerKey.roleAll] as? String == "dev.zed.zed")
        #expect(record[HandlerKey.modificationDate] as? Int == 42)
        #expect(record[HandlerKey.preferredVersions] as? [String: String] == [HandlerKey.roleAll: "-"])
        #expect(record[HandlerKey.contentTag] == nil)
    }

    @Test func extensionTagRecordHasTagAndTagClass() {
        let record = HandlerRecords.record(for: .extensionTag("rs"), bundleID: "dev.zed.zed", modificationDate: 7)
        #expect(record[HandlerKey.contentTag] as? String == "rs")
        #expect(record[HandlerKey.contentTagClass] as? String == HandlerKey.filenameExtensionClass)
        #expect(record[HandlerKey.roleAll] as? String == "dev.zed.zed")
        #expect(record[HandlerKey.contentType] == nil)
    }

    @Test func mergeReplacesMatchingEntriesAndKeepsTheRest() throws {
        let urlScheme: HandlerRecord = ["LSHandlerURLScheme": "https", HandlerKey.roleAll: "com.brave.browser"]
        let otherType: HandlerRecord = [HandlerKey.contentType: "public.png", HandlerKey.roleAll: "com.apple.preview"]
        let oldJSON: HandlerRecord = [HandlerKey.contentType: "Public.JSON", "LSHandlerRoleViewer": "com.apple.textedit"]
        let oldTag: HandlerRecord = [
            HandlerKey.contentTag: "RS",
            HandlerKey.contentTagClass: HandlerKey.filenameExtensionClass,
            HandlerKey.roleAll: "com.old.editor",
        ]
        let mimeTag: HandlerRecord = [HandlerKey.contentTag: "rs", HandlerKey.contentTagClass: "public.mime-type"]
        let staleDynamic: HandlerRecord = [HandlerKey.contentType: "dyn.short-rs", HandlerKey.roleAll: "com.old.editor"]

        let plan = try HandlerPlanner.plan(
            extensions: ["json", "rs"],
            bundleID: "dev.zed.Zed",
            resolver: FakeResolver(["json": .declared("public.json", ["json"])])
        )
        let merged = HandlerRecords.merging(
            existing: [urlScheme, oldJSON, otherType, oldTag, mimeTag, staleDynamic],
            plan: plan,
            modificationDate: 100
        )

        let expectedNew = plan.matchers.map { HandlerRecords.record(for: $0, bundleID: "dev.zed.zed", modificationDate: 100) }
        #expect(plistEqual(merged, expectedNew + [urlScheme, otherType, mimeTag]))
    }

    @Test func mergeIntoEmptyListAddsEveryPlannedEntry() throws {
        let plan = try HandlerPlanner.plan(extensions: ["go"], bundleID: "dev.zed.Zed", resolver: FakeResolver())
        let merged = HandlerRecords.merging(existing: [], plan: plan, modificationDate: 1)
        #expect(merged.count == 1)
        #expect(merged.first?[HandlerKey.contentTag] as? String == "go")
    }

    @Test func revertingRestoresOnlyWhatThePlanChanged() throws {
        let oldPython: HandlerRecord = [HandlerKey.contentType: "public.python-script", HandlerKey.roleAll: "com.sublimetext.4"]
        let png: HandlerRecord = [HandlerKey.contentType: "public.png", HandlerKey.roleAll: "com.apple.preview"]
        let safari: HandlerRecord = ["LSHandlerURLScheme": "https", HandlerKey.roleAll: "com.apple.safari"]
        let brave: HandlerRecord = ["LSHandlerURLScheme": "https", HandlerKey.roleAll: "com.brave.browser"]
        let backup = [oldPython, png, safari]

        let plan = try HandlerPlanner.plan(
            extensions: ["py"],
            bundleID: "dev.zed.Zed",
            resolver: FakeResolver(["py": .declared("public.python-script", ["py"])])
        )
        let applied = HandlerRecords.merging(existing: backup, plan: plan, modificationDate: 1)
        // Later, outside Switchboard, the browser changes.
        let current = applied.filter { $0["LSHandlerURLScheme"] == nil } + [brave]

        let reverted = HandlerRecords.reverting(current: current, backup: backup, plan: plan)
        #expect(plistEqual(reverted, [oldPython, png, brave]))
    }

    @Test func revertingRemovesEntriesThatDidNotExistBefore() throws {
        let plan = try HandlerPlanner.plan(extensions: ["go"], bundleID: "dev.zed.Zed", resolver: FakeResolver())
        let applied = HandlerRecords.merging(existing: [], plan: plan, modificationDate: 1)
        #expect(HandlerRecords.reverting(current: applied, backup: [], plan: plan).isEmpty)
    }

    @Test func matcherAccessors() {
        #expect(HandlerMatcher.contentType("a").contentTypeID == "a")
        #expect(HandlerMatcher.contentType("a").extensionTag == nil)
        #expect(HandlerMatcher.extensionTag("b").extensionTag == "b")
        #expect(HandlerMatcher.extensionTag("b").contentTypeID == nil)
    }
}
