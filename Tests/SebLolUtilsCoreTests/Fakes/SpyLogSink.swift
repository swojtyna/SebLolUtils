import SebLolUtilsCore

final class SpyLogSink: LogSink {

    struct Entry: Equatable {

        let level: LogLevel
        let message: String
    }

    private(set) var entries: [Entry] = []

    func log(_ level: LogLevel, _ message: String) {
        entries.append(Entry(level: level, message: message))
    }
}
