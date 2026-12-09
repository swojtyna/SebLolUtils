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

    nonisolated struct WindowRow: Sendable, CustomTestStringConvertible {

        let name: String
        let windows: [WindowEntry]
        let match: GameState

        var testDescription: String { name }

        init(_ name: String, _ windows: [WindowEntry], _ match: GameState) {
            self.name = name
            self.windows = windows
            self.match = match
        }
    }

    nonisolated static let safari = "com.apple.Safari"
    nonisolated static let game = KnownBundleIDs.gameClient
    nonisolated static let lobby = KnownBundleIDs.leagueClient
    nonisolated static let gamePID: Int32 = 42
    nonisolated static let visible = [window(width: 1920, height: 1080, layer: 0)]
    nonisolated static let shieldingLayer = 2_147_483_628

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

    /// Shapes measured on a real Mac (CGWindowList, on-screen only, GameClient frontmost and active in every sample).
    nonisolated static let windowRows: [WindowRow] = [
        WindowRow(
            "fullscreen exclusive visible: two shielding windows",
            [
                window(width: 1920, height: 1080, layer: shieldingLayer),
                window(width: 1920, height: 1080, layer: shieldingLayer + 1),
            ],
            .frontmost,
        ),
        WindowRow("minimized or ⌘Tabbed away: no on-screen window", [], .background),
        WindowRow("windowed or borderless: layer-0 window", [window(width: 1280, height: 720, layer: 0)], .frontmost),
        WindowRow("only a zero-size window", [window(width: 0, height: 0, layer: 0)], .background),
        WindowRow("only a tiny helper window", [window(width: 1, height: 1, layer: shieldingLayer)], .background),
        WindowRow("only a transparent window", [window(width: 1920, height: 1080, layer: 0, alpha: 0)], .background),
        WindowRow("another process's window", [window(width: 1920, height: 1080, layer: 0, pid: 7)], .background),
        WindowRow(
            "tiny helper plus the shielding window",
            [window(width: 1, height: 1, layer: 0), window(width: 1920, height: 1080, layer: shieldingLayer)],
            .frontmost,
        ),
    ]

    @Test("Derives the match state and lobby flag from what is running now", arguments: rows)
    func derivationTable(row: Row) {
        let snapshot = RunningAppsSnapshot(
            runningBundleIDs: row.running,
            frontmostBundleID: row.frontmost,
            frontmostPID: Self.gamePID,
        )

        let sut = LeagueState(snapshot: snapshot, windows: Self.visible)

        #expect(sut == LeagueState(match: row.match, isClientOpen: row.isClientOpen))
    }

    @Test("Frontmost GameClient counts as frontmost only while it shows a window", arguments: windowRows)
    func windowTable(row: WindowRow) {
        let snapshot = RunningAppsSnapshot(
            runningBundleIDs: [Self.game],
            frontmostBundleID: Self.game,
            frontmostPID: Self.gamePID,
        )

        let sut = LeagueState(snapshot: snapshot, windows: row.windows)

        #expect(sut.match == row.match)
    }

    @Test("A visible game window does not make a background match frontmost")
    func visibleButNotFrontmost() {
        let snapshot = RunningAppsSnapshot(
            runningBundleIDs: [Self.game],
            frontmostBundleID: Self.safari,
            frontmostPID: 7,
        )

        let sut = LeagueState(snapshot: snapshot, windows: Self.visible)

        #expect(sut.match == .background)
    }

    @Test("Game counts as active only where the policy says", arguments: GameState.allCases, ActivationPolicy.allCases)
    func activationTable(state: GameState, policy: ActivationPolicy) {
        let expected = state == .frontmost || (state == .background && policy == .whileRunning)

        #expect(state.isActive(under: policy) == expected)
    }

    nonisolated static func window(
        width: Double,
        height: Double,
        layer: Int,
        alpha: Double = 1,
        pid: Int32 = gamePID,
    ) -> WindowEntry {
        WindowEntry(pid: pid, bounds: ScreenRect(x: 0, y: 0, width: width, height: height), layer: layer, alpha: alpha)
    }
}
