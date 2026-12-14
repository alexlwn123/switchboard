import Foundation
import Testing
@testable import SwitchboardCore

@Suite("AppRanking")
struct AppRankingTests {
    let zed = app("dev.zed.Zed", "Zed")
    let code = app("com.microsoft.VSCode", "Visual Studio Code")
    let textEdit = app("com.apple.TextEdit", "TextEdit", path: "/System/Applications/TextEdit.app")

    @Test func ranksAppsThatOpenMoreOfTheSelectionFirst() {
        let ranked = AppRanking.rank([[zed, textEdit], [zed, code], [zed, code]], limit: 10)
        #expect(ranked.map(\.id) == [zed.id, code.id, textEdit.id])
    }

    @Test func breaksTiesByName() {
        let ranked = AppRanking.rank([[zed, code]], limit: 10)
        #expect(ranked.map(\.name) == ["Visual Studio Code", "Zed"])
    }

    @Test func respectsTheLimit() {
        #expect(AppRanking.rank([[zed, code, textEdit]], limit: 2).count == 2)
    }

    @Test func countsAnAppOncePerList() {
        let ranked = AppRanking.rank([[code, code, code], [zed], [zed]], limit: 10)
        #expect(ranked.first?.id == zed.id)
    }

    @Test func deduplicatesPreferringInstalledCopies() {
        let stray = app("dev.zed.Zed", "Zed", path: "/Users/me/Downloads/Zed.app")
        let installed = app("DEV.ZED.ZED", "Zed", path: "/Applications/Zed.app")
        let result = AppRanking.deduplicated([stray, textEdit, installed])
        #expect(result.map(\.url.path) == ["/Applications/Zed.app", "/System/Applications/TextEdit.app"])
    }
}

@Suite("AppInfo")
struct AppInfoTests {
    @Test func readsBundleDetails() throws {
        let textEdit = try #require(AppInfo(url: URL(fileURLWithPath: "/System/Applications/TextEdit.app")))
        #expect(textEdit.bundleID == "com.apple.TextEdit")
        #expect(textEdit.name == "TextEdit")
        #expect(textEdit.id == "com.apple.textedit")
    }

    @Test func returnsNilForSomethingThatIsNotAnApp() throws {
        #expect(AppInfo(url: try makeTemporaryDirectory()) == nil)
    }

    @Test func comparesAppsCaseInsensitively() {
        #expect(app("dev.zed.Zed", "Zed").isSameApp(as: app("DEV.ZED.ZED", "Zed")))
        #expect(!app("dev.zed.Zed", "Zed").isSameApp(as: nil))
    }
}

@Suite("SystemTypeResolver (read-only)")
struct SystemTypeResolverTests {
    @Test func resolvesADeclaredTextType() throws {
        let resolved = SystemTypeResolver().resolve(extension: "md")
        let markdown = try #require(resolved.declared.first)
        #expect(markdown.identifier == "net.daringfireball.markdown")
        #expect(markdown.isText)
        #expect(markdown.extensions.contains("md"))
        #expect(!resolved.isDynamic)
    }

    @Test func usesOnlyTheTypeARegularFileWouldGet() {
        // .mp4 is also tagged on MPEG-4 audio; writing that would take over .m4a files too.
        let resolved = SystemTypeResolver().resolve(extension: "mp4")
        #expect(resolved.declared.map(\.identifier) == ["public.mpeg-4"])
        #expect(resolved.declared.first?.isText == false)
    }

    @Test func neverOffersBundleTypes() {
        let resolved = SystemTypeResolver().resolve(extension: "app")
        #expect(resolved.skipped.map(\.identifier).contains("com.apple.application-bundle"))
        #expect(!resolved.declared.map(\.identifier).contains("com.apple.application-bundle"))
    }

    @Test func resolvesAnUnknownExtensionAsDynamic() {
        let resolved = SystemTypeResolver().resolve(extension: "switchboardzzq")
        #expect(resolved.isDynamic)
        #expect(resolved.declared.isEmpty)
        #expect(resolved.dynamicIdentifiers.allSatisfy { $0.hasPrefix("dyn.") })
        #expect(!resolved.dynamicIdentifiers.isEmpty)
    }
}

@Suite("DefaultAppScanner (read-only)")
struct DefaultAppScannerTests {
    @Test func reportsTheCurrentAppAndCandidates() throws {
        let scanner = DefaultAppScanner(probeDirectory: try makeTemporaryDirectory())
        let statuses = scanner.scan(["txt", "png"])
        let text = try #require(statuses["txt"])
        #expect(text.currentApp != nil)
        #expect(!text.candidates.isEmpty)
        #expect(text.typeDescription != nil)
        #expect(statuses["png"]?.currentApp != nil)
    }

    @Test func fallsBackToTypeLookupWhenProbeFilesCannotBeCreated() throws {
        let blocker = try makeTemporaryDirectory().appendingPathComponent("file")
        try Data("x".utf8).write(to: blocker)
        let scanner = DefaultAppScanner(probeDirectory: blocker.appendingPathComponent("probes"))
        #expect(scanner.scan(["txt"])["txt"]?.currentApp != nil)
    }

    @Test func skipsInvalidExtensions() throws {
        let scanner = DefaultAppScanner(probeDirectory: try makeTemporaryDirectory())
        #expect(scanner.scan(["../etc"]).isEmpty)
    }
}
