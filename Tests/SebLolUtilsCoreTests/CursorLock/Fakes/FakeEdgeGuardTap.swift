import SebLolUtilsCore

/// Event tap that records clamps and can be told to refuse `start()`.
final class FakeEdgeGuardTap: EdgeGuardTap {

    var onEvent: ((EdgeGuardTapEvent) -> Void)?
    var refusesStart = false
    private(set) var isRunning = false
    private(set) var clamps: [LockClamp?] = []
    private(set) var startCount = 0
    private(set) var reviveCount = 0

    var clamp: LockClamp? {
        clamps.last.flatMap { $0 }
    }

    func start() -> Bool {
        startCount += 1
        isRunning = !refusesStart
        return isRunning
    }

    func stop() {
        isRunning = false
    }

    func setClamp(_ clamp: LockClamp?) {
        clamps.append(clamp)
    }

    func revive() {
        reviveCount += 1
    }

    func send(_ event: EdgeGuardTapEvent) {
        onEvent?(event)
    }
}
