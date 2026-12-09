import CoreGraphics

/// Moves the cursor to `point` (global top-left points) without generating an event, keeping input live: the local
/// events suppression interval is set to 0 first (a warp otherwise freezes mouse input for 0.25 s), and the cursor is
/// re-associated with the mouse right after (SDL's trick). The association is never set to 0 anywhere, so the cursor
/// is never detached.
nonisolated func warpCursor(to point: CGPoint) {
    CGEventSource(stateID: .combinedSessionState)?.localEventsSuppressionInterval = 0
    CGWarpMouseCursorPosition(point)
    CGAssociateMouseAndMouseCursorPosition(1)
}
