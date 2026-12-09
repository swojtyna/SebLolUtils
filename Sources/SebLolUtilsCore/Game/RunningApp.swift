/// Public metadata of one running process, as the workspace reports it.
public struct RunningApp: Equatable, Sendable {

    public let pid: Int32
    public let bundleID: String?
    public let isTerminated: Bool

    public init(pid: Int32, bundleID: String?, isTerminated: Bool = false) {
        self.pid = pid
        self.bundleID = bundleID
        self.isTerminated = isTerminated
    }
}
