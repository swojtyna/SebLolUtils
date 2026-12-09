import Foundation

/// A NUL-terminated C string returned by `sysctlbyname`, trimmed; nil when empty.
nonisolated func stringFromSysctlBytes(_ bytes: [CChar]) -> String? {
    let utf8 = bytes.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
    let text = String(bytes: utf8, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
    return text?.isEmpty == false ? text : nil
}
