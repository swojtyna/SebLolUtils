import Foundation

/// Restore League Cursor (ADR-022, the only exception to rule 2): while the match is frontmost, polls the on-screen
/// cursor at 4 Hz and presses "A" once when the League cursor has turned into the macOS arrow. The press makes the
/// game redraw its cursor (attack-move targeting). Off by default; needs Accessibility (the host asks and polls).
///
/// Changes no system setting, so there is no journal and nothing to restore: turning it off just stops the timer.
@MainActor
public final class CursorRestoreFeature: Feature {

    nonisolated public static let pollInterval: TimeInterval = 0.25
    /// How long a window list read serves the poll. A press always reads it again first.
    nonisolated public static let windowRefreshInterval: TimeInterval = 1

    // MARK: - Properties

    public let descriptor = CursorRestoreMenuText.descriptor
    public var onChange: (() -> Void)?

    private let env: CursorRestoreEnvironment
    private var context = FeatureContext()
    private var tracker = CursorRestoreTracker()
    private var snapshot: GameWindowSnapshot?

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
                + "cooldownWaits=\(counts.cooldownWaits) outsidePolls=\(counts.outsidePolls) "
                + "focusWaits=\(counts.focusWaits)",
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
        context.isDesiredWhileFrontmost && !tracker.hasGivenUp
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
        snapshot = nil
    }

    func tick() {
        guard let shape = env.probe.currentShape() else {
            return
        }
        let now = env.clock.now
        guard isPointerOverGame(in: cachedSnapshot(at: now)) else {
            tracker.observeOutside()
            return
        }
        let isArrow = ArrowMatcher.isArrow(shape, arrow: env.probe.arrowShape)
        if tracker.observe(isArrow: isArrow, at: now, isButtonDown: env.buttons.isAnyButtonDown) {
            pressIfSafe(at: now)
        }
        if tracker.hasGivenUp {
            env.logger.log(.error, "Cursor Restore: pressing A did not bring the League cursor back, stopped")
            stopWatching()
            onChange?()
        }
    }

    func cachedSnapshot(at now: Date) -> GameWindowSnapshot {
        if let snapshot, now >= snapshot.takenAt, now.timeIntervalSince(snapshot.takenAt) < Self.windowRefreshInterval {
            return snapshot
        }
        return freshSnapshot(at: now)
    }

    func freshSnapshot(at now: Date) -> GameWindowSnapshot {
        let fresh = GameWindowSnapshot(
            gamePID: env.windows.gamePID(),
            windows: env.windows.windows(),
            displays: env.windows.displays(),
            takenAt: now,
        )
        snapshot = fresh
        return fresh
    }

    func isPointerOverGame(in snapshot: GameWindowSnapshot) -> Bool {
        guard let point = env.focus.pointerLocation() else {
            return false
        }
        return PointerPlacement.isOverGame(
            point,
            windows: snapshot.windows,
            gamePID: snapshot.gamePID,
            displays: snapshot.displays,
        )
    }

    /// Right before posting, read live (R2 S-M1, P5, R2V): the game is the frontmost app, its window is the topmost one
    /// under the pointer, no menu of this app is open and no overlay floats anywhere on the game's display, so an
    /// overlay (even one away from the pointer) or an app switch the workspace has not reported yet never gets the key.
    func isSafeToPress(at now: Date) -> Bool {
        guard !env.focus.isOwnMenuOpen() else {
            return false
        }
        let fresh = freshSnapshot(at: now)
        guard let gamePID = fresh.gamePID, env.focus.frontmostPID() == gamePID, isPointerOverGame(in: fresh),
              let point = env.focus.pointerLocation(),
              let display = fresh.displays.first(where: { $0.bounds.contains(point) })
        else {
            return false
        }
        return !OverlayCheck.hasOverlay(on: display, windows: fresh.windows, gamePID: gamePID, ownPID: env.focus.ownPID)
    }

    func pressIfSafe(at now: Date) {
        if isSafeToPress(at: now) {
            press(at: now)
        } else {
            tracker.recordFocusWait()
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
