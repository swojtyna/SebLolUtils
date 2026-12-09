import SebLolUtilsCore

/// One side effect performed through a fake, so tests can assert cross-fake ordering (persist before write).
enum FakeCall: Equatable {

    case save(RecoveryRecord)
    case clear
    case moveCorruptAside
    case write(Int32, PointerDeviceID)
}
