import SebLolUtilsCore
import Testing

@Suite("League state derivation")
struct LeagueStateTests {

    nonisolated struct Row: Sendable, CustomTestStringConvertible {

        let name: String
        let running: [String]
        let frontmost: String?
        let match: GameState
        let isClientOpen: Bool

        var testDescription: String { name }

        init(_ name: String, _ running: [String], _ frontmost: String?, _ match: GameState, _ isClientOpen: Bool) {
            self.name = name
            self.running = running
            self.frontmost = frontmost
            self.match = match
            self.isClientOpen = isClientOpen
        }
    }

    nonisolated static let safari = "com.apple.Safari"
    nonisolated static let game = KnownBundleIDs.gameClient
    nonisolated static let lobby = KnownBundleIDs.leagueClient

    nonisolated static let rows: [Row] = [
        Row("nothing", [], nil, .notRunning, false),
        Row("other app", [safari], safari, .notRunning, false),
        Row("lobby frontmost", [lobby], lobby, .notRunning, true),
        Row("match frontmost", [lobby, game], game, .frontmost, true),
        Row("match behind lobby", [lobby, game], lobby, .background, true),
        Row("match behind browser, no lobby", [game, safari], safari, .background, false),
        Row("frontmost before it shows in the running list", [], game, .frontmost, false),
        Row("32. one of two match instances ended, the other frontmost", [game], game, .frontmost, false),
        Row("two match instances in background", [game, game], nil, .background, false),
    ]

    @Test("Derives the match state and lobby flag from what is running now", arguments: rows)
    func derivationTable(row: Row) {
        let snapshot = RunningAppsSnapshot(runningBundleIDs: row.running, frontmostBundleID: row.frontmost)

        let sut = LeagueState(snapshot: snapshot)

        #expect(sut == LeagueState(match: row.match, isClientOpen: row.isClientOpen))
    }

    @Test("Game counts as active only where the policy says", arguments: GameState.allCases, ActivationPolicy.allCases)
    func activationTable(state: GameState, policy: ActivationPolicy) {
        let expected = state == .frontmost || (state == .background && policy == .whileRunning)

        #expect(state.isActive(under: policy) == expected)
    }

    @Test("Suspected pointer tools are named, sorted, unknown ids ignored")
    func suspectedTools() {
        let running: Set = ["io.github.heyitaki.cataclysm", "com.lujjjh.LinearMouse", "com.apple.finder"]

        #expect(KnownBundleIDs.suspectedPointerTools(running: running) == ["Cataclysm", "LinearMouse"])
    }
}
