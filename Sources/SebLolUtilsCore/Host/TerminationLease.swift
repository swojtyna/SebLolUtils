/// One feature's share of `TerminationLeases`.
@MainActor
final class TerminationLease: TerminationGuard {

    private let id: Int
    private let owner: TerminationLeases

    init(id: Int, owner: TerminationLeases) {
        self.id = id
        self.owner = owner
    }

    func setSuddenTerminationAllowed(_ allowed: Bool) {
        owner.set(allowed, for: id)
    }
}
