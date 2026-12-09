/// `LogSink` that drops every message: the default when nobody needs the log.
public final class NoopLogSink: LogSink {

    public init() {}

    public func log(_ level: LogLevel, _ message: String) {}
}
