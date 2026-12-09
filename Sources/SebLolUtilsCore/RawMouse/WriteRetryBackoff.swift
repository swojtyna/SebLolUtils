import Foundation

/// Spaces out retries of a failing -1 write per device: 2, 4, 8 … seconds, at most 60, measured on the injected clock.
public struct WriteRetryBackoff: Equatable, Sendable {

    public static let firstDelay: TimeInterval = 2
    public static let maxDelay: TimeInterval = 60

    private var failures: [PointerDeviceID: Int] = [:]
    private var nextAttempt: [PointerDeviceID: Date] = [:]

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    public func canAttempt(_ id: PointerDeviceID, at now: Date) -> Bool {
        nextAttempt[id].map { now >= $0 } ?? true
    }

    /// Returns true for the first failure in a row (the one worth logging).
    @discardableResult
    public mutating func recordFailure(of id: PointerDeviceID, at now: Date) -> Bool {
        let count = (failures[id] ?? 0) + 1
        failures[id] = count
        let delay = min(Self.firstDelay * pow(2, Double(count - 1)), Self.maxDelay)
        nextAttempt[id] = now.addingTimeInterval(delay)
        return count == 1
    }

    public mutating func recordSuccess(of id: PointerDeviceID) {
        failures[id] = nil
        nextAttempt[id] = nil
    }

    public mutating func reset() {
        self = Self()
    }
}
