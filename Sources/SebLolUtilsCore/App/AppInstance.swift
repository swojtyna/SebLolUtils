import Foundation

/// One running copy of this app (same bundle id), as the workspace reports it.
public struct AppInstance: Equatable, Sendable {

    public let pid: Int32
    public let launchDate: Date?
    public let isTerminated: Bool

    public init(pid: Int32, launchDate: Date?, isTerminated: Bool = false) {
        self.pid = pid
        self.launchDate = launchDate
        self.isTerminated = isTerminated
    }
}
