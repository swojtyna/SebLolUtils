/// Logging port. Messages must not contain personal data (user paths, serials).
@MainActor
public protocol LogSink: AnyObject {

    func log(_ level: LogLevel, _ message: String)
}
