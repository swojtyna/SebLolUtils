/// Shares one real `TerminationGuard` between features: each feature gets its own lease, and the process allows
/// sudden termination only while every lease allows it. The real guard hears changes only.
@MainActor
public final class TerminationLeases {

    // MARK: - Properties

    private let real: any TerminationGuard
    private var blocking: Set<Int> = []
    private var nextID = 0

    // MARK: - Lifecycle

    public init(guard real: any TerminationGuard) {
        self.real = real
    }

    // MARK: - Public

    /// A guard for one feature. It starts allowed.
    public func lease() -> any TerminationGuard {
        nextID += 1
        return TerminationLease(id: nextID, owner: self)
    }

    func set(_ allowed: Bool, for id: Int) {
        let wasAllowed = blocking.isEmpty
        if allowed {
            blocking.remove(id)
        } else {
            blocking.insert(id)
        }
        if blocking.isEmpty != wasAllowed {
            real.setSuddenTerminationAllowed(blocking.isEmpty)
        }
    }
}
