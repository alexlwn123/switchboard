import Foundation

/// Every category Switchboard offers, and lookups over them.
///
/// The lists deliberately leave out extensions that launch, install or mount things
/// (`.app`, `.command`, `.pkg`, `.dmg`, `.jar` …): giving those to an editor breaks double-click.
/// `.pxd` (Cython) is left out because Pixelmator Pro documents use it.
public enum Catalog {
    public static let categories: [FileCategory] = codeAndText + documents + media + other

    public static var allExtensions: [String] {
        categories.flatMap(\.extensions)
    }

    public static func categories(in group: CategoryGroup) -> [FileCategory] {
        categories.filter { $0.group == group }
    }

    public static func category(containing ext: String) -> FileCategory? {
        let name = ExtensionName.normalize(ext)
        return categories.first { $0.extensions.contains(name) }
    }

    /// Caveats for extensions that mean more than one thing.
    public static let notes: [String: String] = [
        "ts": "macOS also uses .ts for MPEG transport-stream video. Those files will open in this app too.",
        "mts": "Listed here as AVCHD camera video. TypeScript modules (.mts) will open in this app too.",
        "m": "Also used by MATLAB.",
        "cls": "Also used for Visual Basic class modules.",
        "db": "A generic extension. Some apps use .db for data that isn't SQLite.",
        "ipynb": "Jupyter notebooks. Plain text editors show the raw JSON.",
        "applescript": "Script Editor can run these. A text editor can only edit them.",
        "log": "Console usually opens these.",
        "edn": "Adobe Digital Editions also uses .edn for activation keys.",
        "fs": "Also used for GLSL fragment shaders. File-system plug-in bundles are left alone.",
    ]
}
