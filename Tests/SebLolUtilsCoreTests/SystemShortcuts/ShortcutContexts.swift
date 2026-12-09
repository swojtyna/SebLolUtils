import SebLolUtilsCore

/// Contexts used across the Block System Shortcuts tests.
nonisolated enum ShortcutContexts {

    static let match = LeagueState(match: .frontmost, isClientOpen: true)

    static var inMatch: FeatureContext {
        FeatureContext(league: match, isEnabled: true)
    }

    static var afterMatch: FeatureContext {
        FeatureContext(isEnabled: true)
    }

    static var lobby: FeatureContext {
        FeatureContext(league: LeagueState(match: .notRunning, isClientOpen: true), isEnabled: true)
    }

    static var gameInBackground: FeatureContext {
        FeatureContext(league: LeagueState(match: .background, isClientOpen: true), isEnabled: true)
    }
}
