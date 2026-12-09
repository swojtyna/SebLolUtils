@testable import SebLolUtilsSystem
import Testing

@Suite("CGS symbolic hot key service")
struct CGSSymbolicHotKeyServiceTests {

    @Test("Saved setting: the plist flag, Apple default (enabled) when the domain, entry or flag is missing")
    func savedSetting() {
        let plist: [String: Any] = [
            "79": ["enabled": false, "value": ["parameters": [65_535, 123, 262_144], "type": "standard"]],
            "64": ["enabled": true],
            "163": ["value": [:] as [String: Any]],
        ]

        #expect(!savedHotKeyEnabled(79, in: plist))
        #expect(savedHotKeyEnabled(64, in: plist))
        #expect(savedHotKeyEnabled(163, in: plist))
        #expect(savedHotKeyEnabled(118, in: plist))
        #expect(savedHotKeyEnabled(118, in: nil))
    }

    @Test("A non-zero CGError throws; zero does not (fake C functions, the real setter is never called)")
    func setterErrors() throws {
        let failing = CGSSymbolicHotKeyService(
            functions: SymbolicHotKeyFunctions(isEnabled: { _ in true }, setEnabled: { _, _ in 1_000 }),
            readSavedHotKeys: { nil },
        )
        let working = CGSSymbolicHotKeyService(
            functions: SymbolicHotKeyFunctions(isEnabled: { $0 != 79 }, setEnabled: { _, _ in 0 }),
            readSavedHotKeys: { nil },
        )

        #expect(throws: SymbolicHotKeyError(hotKey: 79, code: 1_000)) {
            try failing.setEnabled(false, hotKey: 79)
        }
        try working.setEnabled(false, hotKey: 79)
        #expect(!working.isEnabled(79))
        #expect(working.isEnabled(64))
    }
}
