import SebLolUtilsCore
import Testing

@Suite("Feature context")
struct FeatureContextTests {

    nonisolated struct Row: Sendable, CustomTestStringConvertible {

        let name: String
        let context: FeatureContext
        let expected: Bool

        var testDescription: String { name }
    }

    nonisolated static let match = LeagueState(match: .frontmost, isClientOpen: true)
    nonisolated static let background = LeagueState(match: .background, isClientOpen: true)

    nonisolated static let rows: [Row] = [
        Row(name: "on, match frontmost", context: FeatureContext(league: match, isEnabled: true), expected: true),
        Row(name: "off", context: FeatureContext(league: match), expected: false),
        Row(name: "no game", context: FeatureContext(isEnabled: true), expected: false),
        Row(
            name: "background, frontmost policy",
            context: FeatureContext(league: background, isEnabled: true),
            expected: false,
        ),
        Row(
            name: "background, running policy",
            context: FeatureContext(league: background, policy: .whileRunning, isEnabled: true),
            expected: true,
        ),
        Row(
            name: "permission missing",
            context: FeatureContext(league: match, isEnabled: true, hasPermissions: false),
            expected: false,
        ),
        Row(name: "asleep", context: FeatureContext(league: match, isEnabled: true, isSleeping: true), expected: false),
        Row(
            name: "session inactive",
            context: FeatureContext(league: match, isEnabled: true, isSessionActive: false),
            expected: false,
        ),
        Row(
            name: "terminating",
            context: FeatureContext(league: match, isEnabled: true, isTerminating: true),
            expected: false,
        ),
    ]

    @Test("A feature is desired only when on, permitted, in an active match, awake and not quitting", arguments: rows)
    func desiredTable(row: Row) {
        #expect(row.context.isDesired == row.expected)
    }

    @Test("Frontmost-only features: a background match is never enough, whatever the policy",
          arguments: ActivationPolicy.allCases)
    func desiredWhileFrontmost(policy: ActivationPolicy) {
        let background = LeagueState(match: .background, isClientOpen: true)
        let frontmost = LeagueState(match: .frontmost, isClientOpen: true)

        #expect(!FeatureContext(league: background, policy: policy, isEnabled: true).isDesiredWhileFrontmost)
        #expect(FeatureContext(league: frontmost, policy: policy, isEnabled: true).isDesiredWhileFrontmost)
    }
}
