import Testing
@testable import SwitchboardCore

@Suite("ExtensionName")
struct ExtensionNameTests {
    @Test(arguments: [
        (".MD", "md"),
        ("  Rs \n", "rs"),
        ("..tar", "tar"),
        ("C++", "c++"),
        ("json", "json"),
    ])
    func normalizes(raw: String, expected: String) {
        #expect(ExtensionName.normalize(raw) == expected)
    }

    @Test(arguments: ["md", "c++", "h++", "f90", "3gp", "tar-gz", "a_b"])
    func acceptsValidNames(name: String) {
        #expect(ExtensionName.isValid(name))
    }

    @Test(arguments: ["", "has space", "dot.ted", "../x", "über", "MD", "-md", String(repeating: "a", count: 33)])
    func rejectsInvalidNames(name: String) {
        #expect(!ExtensionName.isValid(name))
    }
}

@Suite("BundleIdentifier")
struct BundleIdentifierTests {
    @Test(arguments: ["com.microsoft.VSCode", "dev.zed.Zed", "com.todesktop.230313mzl4w4u92", "org.videolan.vlc", "com.sublimetext.4"])
    func acceptsRealBundleIDs(id: String) {
        #expect(BundleIdentifier.isValid(id))
    }

    @Test(arguments: ["", " ", "has space", "a/b", ".leading", "com.example.<script>"])
    func rejectsMalformedBundleIDs(id: String) {
        #expect(!BundleIdentifier.isValid(id))
    }
}

@Suite("SelectionState")
struct SelectionStateTests {
    @Test func togglingAddsThenRemoves() {
        let empty = SelectionState()
        let one = empty.toggling("md")
        #expect(one.contains("md"))
        #expect(!one.toggling("md").contains("md"))
    }

    @Test func togglingReturnsANewValue() {
        let original = SelectionState(selected: ["md"])
        _ = original.toggling("rs")
        #expect(original.selected == ["md"])
    }

    @Test func settingManyAtOnce() {
        let on = SelectionState().setting(["a", "b", "c"], to: true)
        #expect(on.count == 3)
        let off = on.setting(["a", "b"], to: false)
        #expect(off.selected == ["c"])
    }

    @Test func checkStateReflectsSelection() {
        let state = SelectionState(selected: ["a", "b"])
        #expect(state.checkState(for: ["a", "b"]) == .on)
        #expect(state.checkState(for: ["a", "z"]) == .mixed)
        #expect(state.checkState(for: ["y", "z"]) == .off)
        #expect(state.checkState(for: []) == .off)
    }

    @Test func countsSelectedWithinASubset() {
        let state = SelectionState(selected: ["a", "b", "x"])
        #expect(state.selectedCount(in: ["a", "b", "c"]) == 2)
        #expect(state.isEmpty == false)
        #expect(SelectionState().isEmpty)
    }
}
