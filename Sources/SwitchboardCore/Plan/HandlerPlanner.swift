import Foundation

/// Turns "open these extensions with that app" into the LaunchServices entries to write.
///
/// Each extension always gets an extension-tag entry. Extensions with declared types also get
/// a content-type entry per type, because LaunchServices ignores tag entries for declared types.
public enum HandlerPlanner {
    public static func plan(extensions rawExtensions: [String], bundleID rawBundleID: String, resolver: any TypeResolving) throws -> HandlerPlan {
        let bundleID = rawBundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard BundleIdentifier.isValid(bundleID) else {
            throw PlanError.invalidBundleID(rawBundleID)
        }
        let extensions = try normalized(rawExtensions)
        let resolved = extensions.map { (ext: $0, type: resolver.resolve(extension: $0)) }
        let types = plannedTypes(resolved, selected: Set(extensions))

        return HandlerPlan(
            bundleID: bundleID.lowercased(),
            extensions: extensions,
            matchers: extensions.map(HandlerMatcher.extensionTag) + types.map { .contentType($0.identifier) },
            obsoleteContentTypes: resolved.flatMap(\.type.dynamicIdentifiers).uniqued(),
            types: types,
            skippedTypes: resolved.flatMap(\.type.skipped).uniqued(by: \.identifier)
        )
    }

    private static func normalized(_ rawExtensions: [String]) throws -> [String] {
        let names = rawExtensions
            .map(ExtensionName.normalize)
            .filter { !$0.isEmpty }
            .uniqued()
            .sorted()
        guard !names.isEmpty else {
            throw PlanError.noExtensions
        }
        if let invalid = names.first(where: { !ExtensionName.isValid($0) }) {
            throw PlanError.invalidExtension(invalid)
        }
        return names
    }

    /// One entry per declared type, in the order extensions were resolved.
    private static func plannedTypes(_ resolved: [(ext: String, type: ResolvedType)], selected: Set<String>) -> [PlannedType] {
        let pairs = resolved.flatMap { item in item.type.declared.map { (ext: item.ext, info: $0) } }
        return pairs.uniqued(by: \.info.identifier).map { first in
            let info = first.info
            return PlannedType(
                identifier: info.identifier,
                typeDescription: info.typeDescription,
                isText: info.isText,
                selectedExtensions: pairs.filter { $0.info.identifier == info.identifier }.map(\.ext),
                otherExtensions: info.extensions.filter { !selected.contains($0) }.uniqued().sorted()
            )
        }
    }
}
