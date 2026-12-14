import Foundation

/// The sidebar section a category is listed under.
public enum CategoryGroup: String, CaseIterable, Identifiable, Sendable {
    case codeAndText = "Code & Text"
    case documents = "Documents"
    case media = "Media"
    case other = "Web & Other"

    public var id: String { rawValue }
}

/// A named set of file extensions that usually share one default app.
public struct FileCategory: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    /// SF Symbol name used in the sidebar.
    public let symbol: String
    public let group: CategoryGroup
    public let summary: String
    /// Normalized extensions: lowercase, no leading dot.
    public let extensions: [String]

    public init(id: String, name: String, symbol: String, group: CategoryGroup, summary: String, extensions: [String]) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.group = group
        self.summary = summary
        self.extensions = extensions
    }
}
