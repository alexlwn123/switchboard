import Foundation

/// What a LaunchServices handler entry matches on.
public enum HandlerMatcher: Hashable, Sendable {
    /// A Uniform Type Identifier such as `public.json`.
    case contentType(String)
    /// A filename extension such as `rs`. This is the only form that works for undeclared extensions.
    case extensionTag(String)

    public var contentTypeID: String? {
        if case .contentType(let id) = self { return id }
        return nil
    }

    public var extensionTag: String? {
        if case .extensionTag(let ext) = self { return ext }
        return nil
    }
}

/// A declared type the plan will reassign.
public struct PlannedType: Equatable, Identifiable, Sendable {
    public let identifier: String
    public let typeDescription: String?
    public let isText: Bool
    /// Selected extensions that resolve to this type.
    public let selectedExtensions: [String]
    /// Extensions the user didn't pick that change too, because they share this type.
    public let otherExtensions: [String]

    public var id: String { identifier }

    public init(identifier: String, typeDescription: String?, isText: Bool, selectedExtensions: [String], otherExtensions: [String]) {
        self.identifier = identifier
        self.typeDescription = typeDescription
        self.isText = isText
        self.selectedExtensions = selectedExtensions
        self.otherExtensions = otherExtensions
    }
}

/// Everything Switchboard will write for one "open these with that app" request.
public struct HandlerPlan: Equatable, Sendable {
    /// Lowercased, as LaunchServices stores it.
    public let bundleID: String
    /// Normalized and sorted.
    public let extensions: [String]
    /// Entries to write, in order.
    public let matchers: [HandlerMatcher]
    /// Old `dyn.` entries to drop so they can't override the new extension entries.
    public let obsoleteContentTypes: [String]
    public let types: [PlannedType]
    /// Bundle and executable types that share an extension but are left alone.
    public let skippedTypes: [TypeInfo]

    public var sideEffects: [PlannedType] {
        types.filter { !$0.otherExtensions.isEmpty }
    }

    public var nonTextTypes: [PlannedType] {
        types.filter { !$0.isText }
    }
}

public enum PlanError: Error, Equatable, LocalizedError {
    case noExtensions
    case invalidExtension(String)
    case invalidBundleID(String)

    public var errorDescription: String? {
        switch self {
        case .noExtensions:
            "Select at least one file extension."
        case .invalidExtension(let ext):
            "“\(ext)” isn't a valid file extension."
        case .invalidBundleID(let id):
            "“\(id)” isn't a valid app bundle identifier."
        }
    }
}
