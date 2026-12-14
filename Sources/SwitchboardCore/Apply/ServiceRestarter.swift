import Foundation

public struct CommandResult: Equatable, Sendable {
    public let status: Int32
    public let output: String

    public init(status: Int32, output: String) {
        self.status = status
        self.output = output
    }
}

public protocol CommandRunning: Sendable {
    func run(_ executable: String, arguments: [String]) throws -> CommandResult
}

/// Runs a command and waits for it, capturing stdout and stderr together.
public struct ProcessRunner: CommandRunning {
    public init() {}

    public func run(_ executable: String, arguments: [String]) throws -> CommandResult {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return CommandResult(status: process.terminationStatus, output: String(decoding: data, as: UTF8.self))
    }
}

public protocol ServiceRestarting: Sendable {
    func restart() throws
}

public enum RestartError: Error, Equatable, LocalizedError {
    case commandFailed(status: Int32, output: String)

    public var errorDescription: String? {
        switch self {
        case .commandFailed(let status, let output):
            "Restarting lsd failed (exit \(status))\(output.isEmpty ? "" : ": \(output)")."
        }
    }
}

/// Restarts the current user's `lsd`, which only reads handler preferences when it starts.
/// launchd relaunches it on demand. The system-wide `lsd` that runs as root is left alone.
public struct LaunchServicesRestarter: ServiceRestarting {
    let runner: any CommandRunning
    let userName: String

    public init(runner: any CommandRunning = ProcessRunner(), userName: String = NSUserName()) {
        self.runner = runner
        self.userName = userName
    }

    public func restart() throws {
        let result = try runner.run("/usr/bin/killall", arguments: ["-u", userName, "lsd"])
        guard result.status == 0 else {
            throw RestartError.commandFailed(
                status: result.status,
                output: result.output.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
    }
}
