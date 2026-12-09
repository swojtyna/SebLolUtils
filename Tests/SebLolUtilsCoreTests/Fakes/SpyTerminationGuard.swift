import SebLolUtilsCore

final class SpyTerminationGuard: TerminationGuard {

    private(set) var calls: [Bool] = []

    func setSuddenTerminationAllowed(_ allowed: Bool) {
        calls.append(allowed)
    }
}
