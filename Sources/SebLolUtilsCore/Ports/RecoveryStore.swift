public protocol RecoveryStore: AnyObject {

    func load() -> RecoveryLoadResult
    func save(_ record: RecoveryRecord) throws
    func clear() throws
}
