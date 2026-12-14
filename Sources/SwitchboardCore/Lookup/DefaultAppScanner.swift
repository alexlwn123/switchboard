import AppKit
import UniformTypeIdentifiers

/// What currently opens one extension, and which apps could.
public struct ExtensionStatus: Equatable, Sendable {
    public let ext: String
    public let typeDescription: String?
    public let currentApp: AppInfo?
    public let candidates: [AppInfo]
}

/// Looks up current defaults the way Finder does: by asking about a real (empty) file per extension.
/// Asking about the type alone misses entries keyed by extension. Read-only.
public struct DefaultAppScanner: Sendable {
    public let probeDirectory: URL

    public init(probeDirectory: URL = FileManager.default.temporaryDirectory.appendingPathComponent("SwitchboardProbe", isDirectory: true)) {
        self.probeDirectory = probeDirectory
    }

    public func scan(_ extensions: [String]) -> [String: ExtensionStatus] {
        let canProbe = (try? FileManager.default.createDirectory(at: probeDirectory, withIntermediateDirectories: true)) != nil
        let statuses = extensions
            .filter(ExtensionName.isValid)
            .map { status(for: $0, canProbe: canProbe) }
        return Dictionary(statuses.map { ($0.ext, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func status(for ext: String, canProbe: Bool) -> ExtensionStatus {
        let workspace = NSWorkspace.shared
        let type = UTType(filenameExtension: ext)
        let description = type.flatMap { $0.isDynamic ? nil : $0.localizedDescription }

        if canProbe, let file = probeFile(for: ext) {
            return ExtensionStatus(
                ext: ext,
                typeDescription: description,
                currentApp: workspace.urlForApplication(toOpen: file).flatMap(AppInfo.init(url:)),
                candidates: AppRanking.deduplicated(workspace.urlsForApplications(toOpen: file).compactMap(AppInfo.init(url:)))
            )
        }
        guard let type else {
            return ExtensionStatus(ext: ext, typeDescription: nil, currentApp: nil, candidates: [])
        }
        return ExtensionStatus(
            ext: ext,
            typeDescription: description,
            currentApp: workspace.urlForApplication(toOpen: type).flatMap(AppInfo.init(url:)),
            candidates: AppRanking.deduplicated(workspace.urlsForApplications(toOpen: type).compactMap(AppInfo.init(url:)))
        )
    }

    private func probeFile(for ext: String) -> URL? {
        let url = probeDirectory.appendingPathComponent("probe.\(ext)")
        if FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        return FileManager.default.createFile(atPath: url.path, contents: Data()) ? url : nil
    }
}
