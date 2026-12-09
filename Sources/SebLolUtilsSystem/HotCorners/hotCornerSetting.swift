import SebLolUtilsCore

/// A corner's setting from raw preference values; a missing or non-integral value reads as absent.
nonisolated func hotCornerSetting(action: Any?, modifier: Any?) -> HotCornerSetting {
    HotCornerSetting(action: intValue(action), modifier: intValue(modifier))
}
