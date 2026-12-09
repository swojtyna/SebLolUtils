public enum RecoveryLoadResult: Equatable, Sendable {

    case none
    case record(RecoveryRecord)
    case corrupt
}
