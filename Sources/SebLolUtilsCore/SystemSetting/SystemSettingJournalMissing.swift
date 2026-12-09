/// Thrown inside `SystemSettingFeature.save` when the feature has no journal; never escapes it.
struct SystemSettingJournalMissing: Error {}
