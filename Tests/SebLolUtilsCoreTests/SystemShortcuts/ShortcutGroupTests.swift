import SebLolUtilsCore
import Testing

@Suite("Shortcut groups")
struct ShortcutGroupTests {

    @Test("No group contains ⌘Tab or a screenshot shortcut, and no hot key is in two groups")
    func disjointAndSafe() {
        let all = ShortcutGroup.allCases.flatMap(\.hotKeys)

        #expect(Set(all).isDisjoint(with: ShortcutGroup.neverBlocked))
        #expect(Set(all).count == all.count)
    }

    @Test("Spaces covers ⌃← ⌃→ (79–82) and Desktop 1–9 (118–126)")
    func spaces() {
        #expect(ShortcutGroup.spaces.hotKeys == [79, 80, 81, 82, 118, 119, 120, 121, 122, 123, 124, 125, 126])
    }
}
