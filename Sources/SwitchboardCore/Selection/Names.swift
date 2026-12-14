import Foundation

/// Rules for file extension names as Switchboard stores them: lowercase, no leading dot.
public enum ExtensionName {
    public static let maxLength = 32

    private static let firstCharacters = Set("abcdefghijklmnopqrstuvwxyz0123456789")
    private static let otherCharacters = firstCharacters.union("+_-")

    /// Trims whitespace, drops leading dots and lowercases: `" .MD"` becomes `"md"`.
    public static func normalize(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.drop(while: { $0 == "." })).lowercased()
    }

    /// Whether a normalized name is safe to use as an extension (and as a probe file name).
    public static func isValid(_ name: String) -> Bool {
        guard let first = name.first, name.count <= maxLength, firstCharacters.contains(first) else {
            return false
        }
        return name.allSatisfy { otherCharacters.contains($0) }
    }
}

/// Rules for app bundle identifiers such as `com.microsoft.VSCode`.
public enum BundleIdentifier {
    public static let maxLength = 255

    private static let firstCharacters = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
    private static let otherCharacters = firstCharacters.union(".-_")

    public static func isValid(_ identifier: String) -> Bool {
        guard let first = identifier.first, identifier.count <= maxLength, firstCharacters.contains(first) else {
            return false
        }
        return identifier.allSatisfy { otherCharacters.contains($0) }
    }
}
