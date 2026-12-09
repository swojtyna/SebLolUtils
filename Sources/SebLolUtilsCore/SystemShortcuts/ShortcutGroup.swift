/// A group of macOS symbolic hot keys that Block System Shortcuts turns off during a match, one checkbox each in the
/// feature's submenu, all on by default (ADR-020).
///
/// IDs are WindowServer `CGSSymbolicHotKey` numbers, the keys of `AppleSymbolicHotKeys` in
/// `com.apple.symbolichotkeys`. Sources: NUIKit/CGSInternal `CGSHotKeys.h` and LinearMouse KeyKit
/// `SymbolicHotKey.swift` (32–37, 64, 65, 79–82); 118–126, 160 and 163 from the plist on macOS 26.7 (118 = ⌃1, key
/// code 18; 160 = Launchpad, key code 131; 163 = Notification Center, no default key) and the research in
/// `.ai/research/match-profile.md` §4. Never blocked: ⌘Tab (1, 2) and screenshots (28–31, 184), see `neverBlocked`.
public enum ShortcutGroup: String, CaseIterable, Codable, Sendable {

    /// 32 Mission Control (⌃↑), 34 its slow variant (⇧); 33 Application windows (⌃↓), 35 slow; 36 Show Desktop
    /// (F11), 37 slow.
    case missionControl
    /// 79/80 Move left a space (⌃←) and slow variant, 81/82 Move right a space (⌃→) and slow variant, 118–126
    /// Switch to Desktop 1–9 (⌃1 … ⌃9; clash with LoL ⌃1–⌃4 emotes).
    case spaces
    /// 64 Show Spotlight search (⌘Space), 65 Show Finder search window (⌥⌘Space), 160 Show Launchpad.
    case spotlight
    /// 163 Show Notification Center.
    case notificationCenter

    // MARK: - Public

    /// ⌘Tab / ⌘⇧Tab (1, 2) and the screenshot shortcuts (28–31, 184): never in any group.
    public static let neverBlocked: Set<Int> = [1, 2, 28, 29, 30, 31, 184]

    public var hotKeys: [Int] {
        switch self {
        case .missionControl:
            [32, 33, 34, 35, 36, 37]
        case .spaces:
            [79, 80, 81, 82] + Array(118 ... 126)
        case .spotlight:
            [64, 65, 160]
        case .notificationCenter:
            [163]
        }
    }

    /// Checkbox title in the submenu.
    public var title: String {
        switch self {
        case .missionControl:
            "Mission Control, App Windows & Show Desktop"
        case .spaces:
            "Switching Spaces (⌃←, ⌃→, ⌃1–9)"
        case .spotlight:
            "Spotlight & Launchpad"
        case .notificationCenter:
            "Notification Center"
        }
    }
}
