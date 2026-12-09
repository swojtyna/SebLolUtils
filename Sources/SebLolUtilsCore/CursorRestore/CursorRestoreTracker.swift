import Foundation

/// Decides, one cursor poll at a time, when to press "A" (ADR-022). Pure value type; time comes from the caller.
///
/// Rules: press only after the League cursor was seen and the arrow then showed for `arrowPollsBeforePress` polls in a
/// row; never while a mouse button is held; at most once per `cooldown`. A press counts as failed when the arrow is
/// still there `verifyDelay` later (or macOS refused it); `maxFailures` failures within `failureWindow` with no
/// success between them stop the tracker until `resetFailures()`.
public struct CursorRestoreTracker: Equatable, Sendable {

    public static let cooldown: TimeInterval = 5
    public static let verifyDelay: TimeInterval = 1
    public static let failureWindow: TimeInterval = 60
    public static let maxFailures = 3
    /// Two polls at 4 Hz: a single odd frame never triggers a press.
    public static let arrowPollsBeforePress = 2

    // MARK: - Properties

    public private(set) var counts = CursorRestoreCounts()
    private var hasSeenGameCursor = false
    private var arrowPolls = 0
    private var needsRestore = false
    private var lastPress: Date?
    private var isAwaitingResult = false
    private var failures: [Date] = []

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    public var hasGivenUp: Bool {
        failures.count >= Self.maxFailures
    }

    /// One poll. Returns true when "A" should be pressed now; then report the outcome with `recordPress`.
    public mutating func observe(isArrow: Bool, at now: Date, isButtonDown: Bool) -> Bool {
        guard isArrow else {
            observeGameCursor()
            return false
        }
        observeArrow(at: now)
        return shouldPress(at: now, isButtonDown: isButtonDown)
    }

    /// A poll with the pointer outside the game window: the arrow there proves nothing. Starts no flip and counts no
    /// failure; the arrow has to show again for `arrowPollsBeforePress` polls inside.
    public mutating func observeOutside() {
        counts.outsidePolls += 1
        arrowPolls = 0
        needsRestore = false
    }

    /// `observe` asked for a press, but the live check found the game not frontmost or not under the pointer.
    public mutating func recordFocusWait() {
        counts.focusWaits += 1
    }

    public mutating func recordPress(succeeded: Bool, at now: Date) {
        lastPress = now
        counts.presses += 1
        if succeeded {
            isAwaitingResult = true
        } else {
            counts.postFailures += 1
            fail(at: now)
        }
    }

    /// Forget what was seen on screen (the match lost focus, the feature paused). Cooldown, failures and counts stay.
    public mutating func resetObservation() {
        hasSeenGameCursor = false
        arrowPolls = 0
        needsRestore = false
        isAwaitingResult = false
    }

    /// Try Again, match ended, toggle off.
    public mutating func resetFailures() {
        failures = []
    }
}

// MARK: - Private

private extension CursorRestoreTracker {

    mutating func observeGameCursor() {
        if isAwaitingResult {
            isAwaitingResult = false
            counts.restored += 1
            failures = []
        }
        hasSeenGameCursor = true
        arrowPolls = 0
        needsRestore = false
    }

    mutating func observeArrow(at now: Date) {
        arrowPolls += 1
        if isAwaitingResult, let lastPress, now.timeIntervalSince(lastPress) >= Self.verifyDelay {
            isAwaitingResult = false
            fail(at: now)
        }
        if hasSeenGameCursor, !needsRestore, arrowPolls >= Self.arrowPollsBeforePress {
            needsRestore = true
            counts.flips += 1
        }
    }

    mutating func shouldPress(at now: Date, isButtonDown: Bool) -> Bool {
        guard needsRestore, !isAwaitingResult, !hasGivenUp else {
            return false
        }
        if isButtonDown {
            counts.heldButtonWaits += 1
            return false
        }
        if let lastPress, now.timeIntervalSince(lastPress) < Self.cooldown {
            counts.cooldownWaits += 1
            return false
        }
        return true
    }

    mutating func fail(at now: Date) {
        counts.failures += 1
        failures = failures.filter { now.timeIntervalSince($0) < Self.failureWindow } + [now]
    }
}
