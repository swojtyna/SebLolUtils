import Foundation

/// Restore League Cursor (ADR-022, the only exception to rule 2): while the match is frontmost, polls the on-screen
/// cursor at 4 Hz and presses "A" once when the League cursor has turned into the macOS arrow. The press makes the
/// game redraw its cursor (attack-move targeting). Off by default; needs Accessibility (the host asks and polls).
///
/// Changes no system setting, so there is no journal and nothing to restore: turning it off just stops the timer.
@MainActor
public final class CursorRestoreFeature: Feature {

    nonisolated public static let pollInterval: TimeInterval = 0.25

    // MARK: - Properties

    public let descriptor = CursorRestoreMenuText.descriptor
    public var onChange: (() -> Void)?

    private let env: CursorRestoreEnvironment
    private var context = FeatureContext()
    private var tracker = CursorRestoreTracker()

    // MARK: - Lifecycle

    public init(environment: CursorRestoreEnvironment) {
        env = environment
    }

    // MARK: - Feature

    /// Nothing to recover: the feature never changes system state.
    public func launch(_ context: FeatureContext) {
        reconcile(context)
    }

    public func reconcile(_ context: FeatureContext) {
        let before = status
        self.context = context
        if context.league.match == .notRunning || !context.isEnabled {
            tracker.resetFailures()
        }
        if shouldWatch {
            startWatching()
        } else {
            stopWatching()
        }
        if before != status {
            onChange?()
        }
    }

    public func perform(_ command: FeatureCommand) {
        switch command {
        case .retry:
            tracker.resetFailures()
            reconcile(context)
        case .restoreNow, .clearNotice, .toggleOption:
            return // Nothing to restore, no notice, no options.
        }
    }

    public func presentation(for context: FeatureContext) -> FeaturePresentation {
        CursorRestoreMenuText.presentation(isEnabled: context.isEnabled, status: status, league: context.league)
    }

    public func diagnostics() -> [String] {
        let counts = tracker.counts
        return [
            "Cursor Restore: enabled=\(context.isEnabled) status=\(status) flips=\(counts.flips) "
                + "presses=\(counts.presses) restored=\(counts.restored) failures=\(counts.failures)",
            "Cursor Restore: postFailures=\(counts.postFailures) heldButtonWaits=\(counts.heldButtonWaits) "
                + "cooldownWaits=\(counts.cooldownWaits)",
        ]
    }

    public func shutdown() {
        stopWatching()
    }
}

// MARK: - Private

private extension CursorRestoreFeature {

    var status: CursorRestoreStatus {
        if tracker.hasGivenUp {
            return .stopped
        }
        return env.timer.isRunning ? .watching : .idle
    }

    /// Only the frontmost match counts, whatever the activation policy: a key must never go to another app.
    var shouldWatch: Bool {
        context.isDesired && context.league.match == .frontmost && !tracker.hasGivenUp
    }

    func startWatching() {
        guard !env.timer.isRunning else {
            return
        }
        env.timer.start(every: Self.pollInterval) { [weak self] in self?.tick() }
    }

    func stopWatching() {
        guard env.timer.isRunning else {
            return
        }
        env.timer.stop()
        tracker.resetObservation()
    }

    func tick() {
        guard let shape = env.probe.currentShape() else {
            return
        }
        let now = env.clock.now
        let isArrow = ArrowMatcher.isArrow(shape, arrow: env.probe.arrowShape)
        if tracker.observe(isArrow: isArrow, at: now, isButtonDown: env.buttons.isAnyButtonDown) {
            press(at: now)
        }
        if tracker.hasGivenUp {
            env.logger.log(.error, "Cursor Restore: pressing A did not bring the League cursor back, stopped")
            stopWatching()
            onChange?()
        }
    }

    func press(at now: Date) {
        let succeeded = env.keys.pressA()
        tracker.recordPress(succeeded: succeeded, at: now)
        if succeeded {
            env.logger.log(.info, "Cursor Restore: arrow detected, pressed A")
        } else {
            env.logger.log(.error, "Cursor Restore: macOS refused the key press")
        }
    }
}
