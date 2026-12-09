/// How long a feature's change to the system outlives the app, which decides what launch recovery does with a record.
public enum RecoveryScope: Equatable, Sendable {

    /// Volatile state (e.g. HID properties) that a reboot resets: a record from another boot is cleared without writes.
    case boot
    /// A preference that survives reboot (e.g. Dock hot corners): a record from any boot is restored, but only where
    /// the current value still equals what the feature wrote.
    case persistent
    /// Dies with the process (event tap, cursor association): no journal; a stray record is cleared.
    case process
}
