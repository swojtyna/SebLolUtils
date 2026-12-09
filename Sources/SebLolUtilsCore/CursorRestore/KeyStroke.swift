/// The exact key events Cursor Restore posts (ADR-022), as plain data so the single synthetic-input exception is
/// pinned by a pure test. The CoreGraphics adapter in System only turns these into real key events.
public struct KeyStroke: Equatable, Sendable {

    // MARK: - Properties

    /// Virtual key code: `kVK_ANSI_A` (0x00), the physical A key position (Q on AZERTY).
    public let keyCode: UInt16
    /// Key-down then key-up, in posting order.
    public let phases: [Bool]
    /// Modifier flags raw value; always 0 (no modifiers).
    public let flags: UInt64

    // MARK: - Lifecycle

    public init(keyCode: UInt16, phases: [Bool], flags: UInt64) {
        self.keyCode = keyCode
        self.phases = phases
        self.flags = flags
    }

    // MARK: - Public

    /// One press of the A key position with no modifiers.
    public static let pressA = Self(keyCode: 0x00, phases: [true, false], flags: 0)
}
