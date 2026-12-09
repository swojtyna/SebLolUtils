import Dispatch
import Foundation

/// SIGTERM / SIGINT / SIGHUP (`kill`, Ctrl-C, terminal closed) run `handler` on the main queue instead of killing the
/// process, so the pointer settings are restored first (raw-mouse.md §2.5). The handler must end the process.
final class SignalTermination {

    // MARK: - Properties

    private let sources: [any DispatchSourceSignal]

    // MARK: - Lifecycle

    init(signals: [Int32] = [SIGTERM, SIGINT, SIGHUP], handler: @escaping @MainActor () -> Void) {
        sources = signals.map { number in
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler {
                MainActor.assumeIsolated(handler)
            }
            source.resume()
            return source
        }
    }
}
