import Foundation

/// One entry of the `LSHandlers` array in LaunchServices' preferences.
public typealias HandlerRecord = [String: Any]

public enum HandlerKey {
    public static let contentType = "LSHandlerContentType"
    public static let contentTag = "LSHandlerContentTag"
    public static let contentTagClass = "LSHandlerContentTagClass"
    public static let roleAll = "LSHandlerRoleAll"
    public static let preferredVersions = "LSHandlerPreferredVersions"
    public static let modificationDate = "LSHandlerModificationDate"
    public static let filenameExtensionClass = "public.filename-extension"
}

/// The entries a plan owns: its content types (including stale `dyn.` ones) and extension tags.
struct HandlerScope {
    let contentTypes: Set<String>
    let tags: Set<String>

    init(_ plan: HandlerPlan) {
        contentTypes = Set((plan.matchers.compactMap(\.contentTypeID) + plan.obsoleteContentTypes).map { $0.lowercased() })
        tags = Set(plan.matchers.compactMap(\.extensionTag).map { $0.lowercased() })
    }

    func contains(_ record: HandlerRecord) -> Bool {
        if let type = record[HandlerKey.contentType] as? String, contentTypes.contains(type.lowercased()) {
            return true
        }
        guard
            let tag = record[HandlerKey.contentTag] as? String,
            record[HandlerKey.contentTagClass] as? String == HandlerKey.filenameExtensionClass
        else {
            return false
        }
        return tags.contains(tag.lowercased())
    }
}

/// Builds `LSHandlers` entries and merges plans in and out of an existing list. Pure functions.
public enum HandlerRecords {
    /// `modificationDate` is whole seconds since 2001-01-01, as LaunchServices writes it.
    public static func record(for matcher: HandlerMatcher, bundleID: String, modificationDate: Int) -> HandlerRecord {
        let common: HandlerRecord = [
            HandlerKey.roleAll: bundleID,
            HandlerKey.preferredVersions: [HandlerKey.roleAll: "-"],
            HandlerKey.modificationDate: modificationDate,
        ]
        switch matcher {
        case .contentType(let id):
            return common.merging([HandlerKey.contentType: id]) { _, new in new }
        case .extensionTag(let ext):
            return common.merging([
                HandlerKey.contentTag: ext,
                HandlerKey.contentTagClass: HandlerKey.filenameExtensionClass,
            ]) { _, new in new }
        }
    }

    /// Drops existing entries the plan replaces, then puts the plan's entries first.
    /// Entries for other types, URL schemes and other tag classes are kept untouched.
    public static func merging(existing: [HandlerRecord], plan: HandlerPlan, modificationDate: Int) -> [HandlerRecord] {
        let scope = HandlerScope(plan)
        let added = plan.matchers.map { record(for: $0, bundleID: plan.bundleID, modificationDate: modificationDate) }
        return added + existing.filter { !scope.contains($0) }
    }

    /// Undoes one plan: its entries go back to what `backup` had, and everything else stays as it is now.
    public static func reverting(current: [HandlerRecord], backup: [HandlerRecord], plan: HandlerPlan) -> [HandlerRecord] {
        let scope = HandlerScope(plan)
        return backup.filter(scope.contains) + current.filter { !scope.contains($0) }
    }
}
