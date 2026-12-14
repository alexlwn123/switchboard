import Foundation
@testable import SwitchboardCore

struct FakeResolver: TypeResolving {
    let types: [String: ResolvedType]

    init(_ types: [String: ResolvedType] = [:]) {
        self.types = types
    }

    func resolve(extension ext: String) -> ResolvedType {
        types[ext] ?? .dynamic(ext)
    }
}

extension ResolvedType {
    static func declared(_ identifier: String, _ extensions: [String], _ description: String? = nil, isText: Bool = true) -> ResolvedType {
        ResolvedType(
            isDynamic: false,
            declared: [TypeInfo(identifier: identifier, typeDescription: description, extensions: extensions, isText: isText)],
            skipped: [],
            dynamicIdentifiers: []
        )
    }

    static func dynamic(_ ext: String) -> ResolvedType {
        ResolvedType(
            isDynamic: true,
            declared: [],
            skipped: [],
            dynamicIdentifiers: ["dyn.long-\(ext)", "dyn.short-\(ext)"]
        )
    }
}

final class FakeStore: HandlerStore, @unchecked Sendable {
    private(set) var handlers: [HandlerRecord]
    private(set) var writeCount = 0
    private let failWrites: Bool

    init(handlers: [HandlerRecord] = [], failWrites: Bool = false) {
        self.handlers = handlers
        self.failWrites = failWrites
    }

    func readHandlers() throws -> [HandlerRecord] {
        handlers
    }

    /// Simulates a change made outside Switchboard, e.g. in Finder.
    func replaceExternally(_ newHandlers: [HandlerRecord]) {
        handlers = newHandlers
    }

    func writeHandlers(_ newHandlers: [HandlerRecord]) throws {
        if failWrites {
            throw StoreError.writeFailed("fake store")
        }
        handlers = newHandlers
        writeCount += 1
    }
}

final class FakeRestarter: ServiceRestarting, @unchecked Sendable {
    private(set) var restartCount = 0
    private let error: (any Error)?

    init(error: (any Error)? = nil) {
        self.error = error
    }

    func restart() throws {
        restartCount += 1
        if let error {
            throw error
        }
    }
}

/// Records the commands a `CommandRunning` fake was asked to run.
final class CallRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [[String]] = []

    var calls: [[String]] {
        lock.withLock { storage }
    }

    func record(_ call: [String]) {
        lock.withLock { storage.append(call) }
    }
}

struct FakeRunner: CommandRunning {
    let result: CommandResult
    let recorder = CallRecorder()

    func run(_ executable: String, arguments: [String]) throws -> CommandResult {
        recorder.record([executable] + arguments)
        return result
    }
}

struct SampleError: Error, LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

func makeTemporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("SwitchboardTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

func plistEqual(_ lhs: [HandlerRecord], _ rhs: [HandlerRecord]) -> Bool {
    (lhs as NSArray).isEqual(to: rhs)
}

func app(_ bundleID: String, _ name: String, path: String? = nil) -> AppInfo {
    AppInfo(bundleID: bundleID, name: name, url: URL(fileURLWithPath: path ?? "/Applications/\(name).app"))
}
