import Foundation

/// How much of a group of extensions is selected.
public enum CheckState: Sendable {
    case on, off, mixed
}

/// The set of extensions the user picked. Every change returns a new value.
public struct SelectionState: Equatable, Sendable {
    public let selected: Set<String>

    public init(selected: Set<String> = []) {
        self.selected = selected
    }

    public var count: Int { selected.count }
    public var isEmpty: Bool { selected.isEmpty }

    public func contains(_ ext: String) -> Bool {
        selected.contains(ext)
    }

    public func toggling(_ ext: String) -> SelectionState {
        setting([ext], to: !contains(ext))
    }

    public func setting(_ extensions: [String], to isOn: Bool) -> SelectionState {
        let changed = Set(extensions)
        return SelectionState(selected: isOn ? selected.union(changed) : selected.subtracting(changed))
    }

    public func selectedCount(in extensions: [String]) -> Int {
        extensions.filter(selected.contains).count
    }

    public func checkState(for extensions: [String]) -> CheckState {
        let picked = selectedCount(in: extensions)
        if picked == 0 { return .off }
        return picked == extensions.count ? .on : .mixed
    }
}
