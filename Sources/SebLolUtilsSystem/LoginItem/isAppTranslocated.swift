/// True when macOS runs the bundle from a randomized App Translocation mount (a quarantined app opened from
/// Downloads or a disk image). A login item registered from there points at a path that disappears.
nonisolated func isAppTranslocated(bundlePath: String) -> Bool {
    bundlePath.contains("/AppTranslocation/")
}
