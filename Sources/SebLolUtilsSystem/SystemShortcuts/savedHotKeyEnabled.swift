/// The user's saved setting for `hotKey` in `com.apple.symbolichotkeys` → `AppleSymbolicHotKeys`
/// (`{"<id>": {enabled: Bool, value: …}}`). A missing domain, entry or flag means Apple's default: enabled.
func savedHotKeyEnabled(_ hotKey: Int, in symbolicHotKeys: Any?) -> Bool {
    guard
        let entries = symbolicHotKeys as? [String: Any],
        let entry = entries[String(hotKey)] as? [String: Any],
        let enabled = entry["enabled"] as? Bool
    else {
        return true
    }
    return enabled
}
