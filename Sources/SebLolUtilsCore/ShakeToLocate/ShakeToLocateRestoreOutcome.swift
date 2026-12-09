/// Result of giving shake back from a journal record.
enum ShakeToLocateRestoreOutcome: Equatable {

    /// Shake is back to the journaled value.
    case restored
    /// The preference no longer holds what we wrote: the user changed it, so it was left alone.
    case userChanged
    /// The call had no effect; the record stays.
    case failed
}
