import Foundation

/// Reads and writes the `LSHandlers` array.
public protocol HandlerStore: Sendable {
    func readHandlers() throws -> [HandlerRecord]
    func writeHandlers(_ handlers: [HandlerRecord]) throws
}

public enum StoreError: Error, Equatable, LocalizedError {
    case unexpectedFormat(String)
    case writeFailed(String)

    public var errorDescription: String? {
        switch self {
        case .unexpectedFormat(let domain):
            "The default-app settings in \(domain) aren't in the expected format, so Switchboard left them alone."
        case .writeFailed(let domain):
            "macOS didn't save the settings to \(domain). Switchboard kept the previous ones."
        }
    }
}

/// Stores handlers through CFPreferences, reading and writing only the current user's settings
/// (not the merged view that includes system or managed defaults).
/// By default this is the real LaunchServices domain; pass an absolute `.plist` path to work on
/// a standalone file instead (tests do this).
public struct PreferencesHandlerStore: HandlerStore {
    public static let launchServicesDomain = "com.apple.LaunchServices/com.apple.launchservices.secure"
    static let handlersKey = "LSHandlers"

    public let domain: String

    public init(domain: String = PreferencesHandlerStore.launchServicesDomain) {
        self.domain = domain
    }

    public func readHandlers() throws -> [HandlerRecord] {
        synchronize()
        guard let value = copyValue() else {
            return []
        }
        guard let handlers = value as? [HandlerRecord] else {
            throw StoreError.unexpectedFormat(domain)
        }
        return handlers
    }

    public func writeHandlers(_ handlers: [HandlerRecord]) throws {
        let previous = copyValue()
        setValue(handlers as NSArray)
        guard synchronize() else {
            setValue(previous)
            throw StoreError.writeFailed(domain)
        }
    }

    private func copyValue() -> CFPropertyList? {
        CFPreferencesCopyValue(Self.handlersKey as CFString, domain as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    private func setValue(_ value: CFPropertyList?) {
        CFPreferencesSetValue(Self.handlersKey as CFString, value, domain as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    @discardableResult
    private func synchronize() -> Bool {
        CFPreferencesSynchronize(domain as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }
}
