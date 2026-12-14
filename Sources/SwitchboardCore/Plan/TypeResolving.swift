import Foundation
import UniformTypeIdentifiers

/// One declared Uniform Type Identifier.
public struct TypeInfo: Equatable, Sendable {
    public let identifier: String
    public let typeDescription: String?
    /// Every extension that maps to this type, e.g. `yml` and `yaml`.
    public let extensions: [String]
    /// Whether the type conforms to `public.text`. `.ts` video, for example, does not.
    public let isText: Bool

    public init(identifier: String, typeDescription: String?, extensions: [String], isText: Bool) {
        self.identifier = identifier
        self.typeDescription = typeDescription
        self.extensions = extensions
        self.isText = isText
    }
}

/// What macOS knows about one filename extension.
public struct ResolvedType: Equatable, Sendable {
    /// True when nothing declares the extension (`.rs`, `.go`, `.toml` …).
    public let isDynamic: Bool
    /// Types to write: the one a regular file gets, then the one a package (folder) document gets.
    public let declared: [TypeInfo]
    /// App, plug-in and executable bundle types. Switchboard never reassigns these.
    public let skipped: [TypeInfo]
    /// Every `dyn.` spelling macOS uses for this extension. The lookup APIs disagree on it.
    public let dynamicIdentifiers: [String]

    public init(isDynamic: Bool, declared: [TypeInfo], skipped: [TypeInfo], dynamicIdentifiers: [String]) {
        self.isDynamic = isDynamic
        self.declared = declared
        self.skipped = skipped
        self.dynamicIdentifiers = dynamicIdentifiers
    }
}

public protocol TypeResolving: Sendable {
    func resolve(extension ext: String) -> ResolvedType
}

/// Resolves extensions the way LaunchServices does for files on disk. Read-only.
///
/// Only the preferred type for a regular file and for a package are used. Other types that also
/// list the extension (MPEG-4 *audio* for `.mp4`) are ignored, because no file would resolve to them.
public struct SystemTypeResolver: TypeResolving {
    public init() {}

    public func resolve(extension ext: String) -> ResolvedType {
        let flat = UTType(filenameExtension: ext)
        let package = UTType(filenameExtension: ext, conformingTo: .package)
        let tagged = UTType.types(tag: ext, tagClass: .filenameExtension, conformingTo: nil)

        let candidates = [flat, package]
            .compactMap { $0 }
            .filter { !$0.isDynamic }
            .uniqued(by: \.identifier)
        let dynamicIDs = ([flat].compactMap { $0 } + tagged)
            .filter(\.isDynamic)
            .map(\.identifier)
            .uniqued()

        return ResolvedType(
            isDynamic: flat?.isDynamic ?? true,
            declared: candidates.filter { !Self.isBundleOrExecutable($0) }.map(Self.info),
            skipped: candidates.filter(Self.isBundleOrExecutable).map(Self.info),
            dynamicIdentifiers: dynamicIDs
        )
    }

    private static func isBundleOrExecutable(_ type: UTType) -> Bool {
        type.conforms(to: .bundle) || type.conforms(to: .executable)
    }

    private static func info(_ type: UTType) -> TypeInfo {
        TypeInfo(
            identifier: type.identifier,
            typeDescription: type.localizedDescription,
            extensions: (type.tags[.filenameExtension] ?? []).map { $0.lowercased() }.uniqued(),
            isText: type.conforms(to: .text)
        )
    }
}

extension Array {
    /// The elements in their original order, keeping the first one for each key.
    func uniqued<Key: Hashable>(by key: (Element) -> Key) -> [Element] {
        var seen = Set<Key>()
        return filter { seen.insert(key($0)).inserted }
    }
}

extension Array where Element: Hashable {
    /// The elements in their original order, without repeats.
    func uniqued() -> [Element] {
        uniqued(by: { $0 })
    }
}
