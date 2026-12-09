import os
import SebLolUtilsCore

/// `LogSink` backed by the unified logging system (`log stream --predicate 'subsystem == "<id>"'`).
public final class OSLogSink: LogSink {

    // MARK: - Properties

    private let logger: Logger

    // MARK: - Lifecycle

    public init(subsystem: String, category: String) {
        logger = Logger(subsystem: subsystem, category: category)
    }

    // MARK: - LogSink

    public func log(_ level: LogLevel, _ message: String) {
        switch level {
        case .debug:
            logger.debug("\(message, privacy: .public)")
        case .info:
            logger.info("\(message, privacy: .public)")
        case .error:
            logger.error("\(message, privacy: .public)")
        }
    }
}
