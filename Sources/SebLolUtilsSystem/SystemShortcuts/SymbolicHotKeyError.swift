/// `CGSSetSymbolicHotKeyEnabled` returned a non-zero `CGError`.
public struct SymbolicHotKeyError: Error, Equatable {

    public let hotKey: Int
    public let code: Int32
}
