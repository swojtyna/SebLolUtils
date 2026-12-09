/// What an `IOKitServiceWatcher` saw: services appeared, or services terminated with the registry ids it could read
/// (`unmapped` when some could not be identified).
nonisolated enum IOKitServiceChange: Equatable, Sendable {
    case appeared
    case terminated(registryIDs: [UInt64], unmapped: Bool)
}
