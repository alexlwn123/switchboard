import Testing
@testable import SwitchboardCore

@Suite("Catalog")
struct CatalogTests {
    /// Extensions that launch, install or mount things. Changing their default app breaks double-click.
    static let blocked: Set<String> = [
        "app", "appex", "bundle", "command", "dmg", "fileloc", "framework", "inetloc", "iso", "jar",
        "kext", "mobileconfig", "mobileprovision", "mpkg", "pkg", "playground", "plist", "plugin",
        "prefpane", "rtfd", "saver", "scpt", "scptd", "shortcut", "terminal", "tool", "webarchive",
        "webloc", "workflow", "xcodeproj", "xcworkspace", "xpc",
        // Owned by apps that aren't editors: Pixelmator Pro documents.
        "pxd",
    ]

    @Test func categoryIDsAreUnique() {
        let ids = Catalog.categories.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test func everyCategoryHasExtensions() {
        for category in Catalog.categories {
            #expect(!category.extensions.isEmpty, "\(category.name) is empty")
        }
    }

    @Test func everyGroupHasCategories() {
        for group in CategoryGroup.allCases {
            #expect(!Catalog.categories(in: group).isEmpty, "\(group.rawValue) is empty")
        }
    }

    @Test func extensionsAreNormalizedAndValid() {
        for ext in Catalog.allExtensions {
            #expect(ExtensionName.normalize(ext) == ext, "\(ext) is not normalized")
            #expect(ExtensionName.isValid(ext), "\(ext) is not a valid extension")
        }
    }

    @Test func noExtensionIsListedTwice() {
        let duplicates = Dictionary(grouping: Catalog.allExtensions, by: { $0 })
            .filter { $0.value.count > 1 }
            .keys
            .sorted()
        #expect(duplicates.isEmpty, "Listed more than once: \(duplicates)")
    }

    @Test func excludesExecutableAndSystemTypes() {
        let found = Set(Catalog.allExtensions).intersection(Self.blocked)
        #expect(found.isEmpty, "Unsafe extensions in catalog: \(found.sorted())")
    }

    @Test func notesReferToCatalogExtensions() {
        for ext in Catalog.notes.keys {
            #expect(Catalog.category(containing: ext) != nil, "Note for .\(ext) has no category")
        }
    }

    @Test func findsTheCategoryForAnExtension() {
        #expect(Catalog.category(containing: "rs")?.id == "code")
        #expect(Catalog.category(containing: ".CSV")?.id == "spreadsheets")
        #expect(Catalog.category(containing: "html")?.id == "web")
        #expect(Catalog.category(containing: "not-a-real-ext") == nil)
    }

    @Test func coversTheCommonCases() {
        let all = Set(Catalog.allExtensions)
        let expected: Set<String> = ["py", "ts", "tsx", "rs", "go", "json", "yaml", "md", "html", "csv", "xlsx", "mp3", "mkv", "png", "pdf", "zip"]
        #expect(expected.isSubset(of: all), "Missing: \(expected.subtracting(all).sorted())")
    }
}
