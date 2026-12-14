import Testing
@testable import SwitchboardCore

@Suite("HandlerPlanner")
struct HandlerPlannerTests {
    let resolver = FakeResolver([
        "md": .declared("net.daringfireball.markdown", ["md", "markdown"], "Markdown"),
        "markdown": .declared("net.daringfireball.markdown", ["md", "markdown"], "Markdown"),
        "html": .declared("public.html", ["html", "htm", "shtml"], "HTML text"),
        "htm": .declared("public.html", ["html", "htm", "shtml"], "HTML text"),
        "py": .declared("public.python-script", ["py"], "Python script"),
        "ts": .declared("public.mpeg-2-transport-stream", ["ts"], "MPEG-2 transport stream", isText: false),
        "pages": ResolvedType(
            isDynamic: false,
            declared: [
                TypeInfo(identifier: "com.apple.iwork.pages.sffpages", typeDescription: "Pages", extensions: ["pages"], isText: false),
                TypeInfo(identifier: "com.apple.iwork.pages.pages", typeDescription: "Pages package", extensions: ["pages"], isText: false),
            ],
            skipped: [],
            dynamicIdentifiers: []
        ),
        "fs": ResolvedType(
            isDynamic: false,
            declared: [TypeInfo(identifier: "org.khronos.glsl.fragment-shader", typeDescription: "Shader", extensions: ["fs", "frag"], isText: true)],
            skipped: [TypeInfo(identifier: "com.apple.file-system-plug-in", typeDescription: "File system plug-in", extensions: ["fs"], isText: false)],
            dynamicIdentifiers: []
        ),
    ])

    @Test func declaredTypeGetsTagAndContentTypeEntries() throws {
        let plan = try HandlerPlanner.plan(extensions: ["py"], bundleID: "dev.zed.Zed", resolver: resolver)
        #expect(plan.matchers == [.extensionTag("py"), .contentType("public.python-script")])
        #expect(plan.obsoleteContentTypes.isEmpty)
    }

    @Test func dynamicTypeGetsOnlyATagEntryAndClearsOldDynamicEntries() throws {
        let plan = try HandlerPlanner.plan(extensions: ["rs"], bundleID: "dev.zed.Zed", resolver: resolver)
        #expect(plan.matchers == [.extensionTag("rs")])
        #expect(plan.obsoleteContentTypes == ["dyn.long-rs", "dyn.short-rs"])
        #expect(plan.types.isEmpty)
    }

    @Test func extensionsSharingATypeProduceOneContentTypeEntry() throws {
        let plan = try HandlerPlanner.plan(extensions: ["md", "markdown"], bundleID: "dev.zed.Zed", resolver: resolver)
        #expect(plan.matchers == [
            .extensionTag("markdown"),
            .extensionTag("md"),
            .contentType("net.daringfireball.markdown"),
        ])
        #expect(plan.types.first?.selectedExtensions == ["markdown", "md"])
    }

    @Test func packageVariantsGetTheirOwnEntries() throws {
        let plan = try HandlerPlanner.plan(extensions: ["pages"], bundleID: "com.microsoft.Word", resolver: resolver)
        #expect(plan.matchers == [
            .extensionTag("pages"),
            .contentType("com.apple.iwork.pages.sffpages"),
            .contentType("com.apple.iwork.pages.pages"),
        ])
    }

    @Test func bundleTypesAreNeverWrittenButAreReported() throws {
        let plan = try HandlerPlanner.plan(extensions: ["fs"], bundleID: "dev.zed.Zed", resolver: resolver)
        #expect(plan.matchers == [.extensionTag("fs"), .contentType("org.khronos.glsl.fragment-shader")])
        #expect(plan.skippedTypes.map(\.identifier) == ["com.apple.file-system-plug-in"])
    }

    @Test func reportsUnselectedExtensionsThatShareAType() throws {
        let plan = try HandlerPlanner.plan(extensions: ["html"], bundleID: "com.brave.Browser", resolver: resolver)
        #expect(plan.sideEffects == [
            PlannedType(
                identifier: "public.html",
                typeDescription: "HTML text",
                isText: true,
                selectedExtensions: ["html"],
                otherExtensions: ["htm", "shtml"]
            ),
        ])
    }

    @Test func noSideEffectsWhenEverySiblingIsSelected() throws {
        let plan = try HandlerPlanner.plan(extensions: ["md", "markdown"], bundleID: "dev.zed.Zed", resolver: resolver)
        #expect(plan.sideEffects.isEmpty)
    }

    @Test func carriesWhetherEachTypeIsText() throws {
        let plan = try HandlerPlanner.plan(extensions: ["ts", "py"], bundleID: "dev.zed.Zed", resolver: resolver)
        #expect(plan.nonTextTypes.map(\.identifier) == ["public.mpeg-2-transport-stream"])
    }

    @Test func normalizesDeduplicatesAndSortsExtensions() throws {
        let plan = try HandlerPlanner.plan(extensions: [".PY", "py", " md "], bundleID: "dev.zed.Zed", resolver: resolver)
        #expect(plan.extensions == ["md", "py"])
    }

    @Test func lowercasesTheBundleID() throws {
        let plan = try HandlerPlanner.plan(extensions: ["py"], bundleID: "com.Microsoft.VSCode", resolver: resolver)
        #expect(plan.bundleID == "com.microsoft.vscode")
    }

    @Test func rejectsAnEmptySelection() {
        #expect(throws: PlanError.noExtensions) {
            try HandlerPlanner.plan(extensions: [" ", ""], bundleID: "dev.zed.Zed", resolver: resolver)
        }
    }

    @Test func rejectsInvalidExtensions() {
        #expect(throws: PlanError.invalidExtension("bad name")) {
            try HandlerPlanner.plan(extensions: ["bad name"], bundleID: "dev.zed.Zed", resolver: resolver)
        }
    }

    @Test func rejectsInvalidBundleIDs() {
        #expect(throws: PlanError.invalidBundleID("not a bundle")) {
            try HandlerPlanner.plan(extensions: ["py"], bundleID: "not a bundle", resolver: resolver)
        }
    }

    @Test func errorsDescribeThemselves() {
        #expect(PlanError.noExtensions.errorDescription?.isEmpty == false)
        #expect(PlanError.invalidExtension("x y").errorDescription?.contains("x y") == true)
        #expect(PlanError.invalidBundleID("q q").errorDescription?.contains("q q") == true)
    }
}
