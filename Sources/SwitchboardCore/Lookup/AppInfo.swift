import Foundation

/// An installed app that can be picked as a default.
public struct AppInfo: Hashable, Identifiable, Sendable {
    public let bundleID: String
    public let name: String
    public let url: URL

    /// Bundle IDs compare case-insensitively; LaunchServices stores them lowercased.
    public var id: String { bundleID.lowercased() }

    public init(bundleID: String, name: String, url: URL) {
        self.bundleID = bundleID
        self.name = name
        self.url = url
    }

    /// Reads the bundle at `url`. Returns nil for anything without a bundle identifier.
    public init?(url: URL) {
        guard let bundleID = Bundle(url: url)?.bundleIdentifier else {
            return nil
        }
        let displayName = FileManager.default.displayName(atPath: url.path)
        let name = displayName.hasSuffix(".app") ? String(displayName.dropLast(4)) : displayName
        self.init(bundleID: bundleID, name: name, url: url)
    }

    public func isSameApp(as other: AppInfo?) -> Bool {
        other?.id == id
    }
}

/// Orders apps for the "Open with" menu.
public enum AppRanking {
    /// Apps that can open more of the selected extensions come first, then by name.
    /// Each inner list holds the apps for one extension.
    public static func rank(_ candidateLists: [[AppInfo]], limit: Int) -> [AppInfo] {
        let counts = candidateLists.reduce(into: [String: Int]()) { counts, apps in
            for id in Set(apps.map(\.id)) {
                counts[id, default: 0] += 1
            }
        }
        let ranked = deduplicated(candidateLists.flatMap { $0 }).sorted { lhs, rhs in
            let left = counts[lhs.id, default: 0]
            let right = counts[rhs.id, default: 0]
            if left != right { return left > right }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
        return Array(ranked.prefix(limit))
    }

    /// One entry per bundle ID, preferring copies in /Applications or /System/Applications.
    public static func deduplicated(_ apps: [AppInfo]) -> [AppInfo] {
        let order = apps.map(\.id).uniqued()
        let best = apps.reduce(into: [String: AppInfo]()) { best, app in
            if best[app.id] == nil || (!isInstalled(best[app.id]) && isInstalled(app)) {
                best[app.id] = app
            }
        }
        return order.compactMap { best[$0] }
    }

    private static func isInstalled(_ app: AppInfo?) -> Bool {
        guard let path = app?.url.path else { return false }
        return path.hasPrefix("/Applications/") || path.hasPrefix("/System/Applications/")
    }
}
