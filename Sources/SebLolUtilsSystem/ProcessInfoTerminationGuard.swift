import Foundation
import SebLolUtilsCore

/// `TerminationGuard` over `ProcessInfo`: disables sudden and automatic termination while devices are held. The
/// ProcessInfo calls are counted, so this keeps them balanced whatever the caller sends.
public final class ProcessInfoTerminationGuard: TerminationGuard {

    private let processInfo: ProcessInfo
    private var isDisabled = false

    // MARK: - Lifecycle

    public init(processInfo: ProcessInfo = .processInfo) {
        self.processInfo = processInfo
    }

    // MARK: - TerminationGuard

    public func setSuddenTerminationAllowed(_ allowed: Bool) {
        guard allowed == isDisabled else {
            return
        }
        isDisabled = !allowed
        if allowed {
            processInfo.enableSuddenTermination()
            processInfo.enableAutomaticTermination(Constants.reason)
        } else {
            processInfo.disableSuddenTermination()
            processInfo.disableAutomaticTermination(Constants.reason)
        }
    }
}

// MARK: - Private

private extension ProcessInfoTerminationGuard {

    enum Constants {

        static let reason = "Restoring pointer settings"
    }
}
