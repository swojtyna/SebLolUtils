import SebLolUtilsCore

final class SpyDockRestarter: DockRestarter {

    private(set) var restarts = 0

    func restartDock() {
        restarts += 1
    }
}
