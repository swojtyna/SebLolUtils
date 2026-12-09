import SebLolUtilsCore

/// Counts "A" presses instead of posting anything.
final class SpyKeyPoster: KeyPoster {

    var succeeds = true
    private(set) var presses = 0

    func pressA() -> Bool {
        presses += 1
        return succeeds
    }
}
