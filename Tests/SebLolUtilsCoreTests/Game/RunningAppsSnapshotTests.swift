import SebLolUtilsCore
import Testing

@Suite("Running apps snapshot from workspace events")
struct RunningAppsSnapshotTests {

    nonisolated struct Row: Sendable, CustomTestStringConvertible {

        let name: String
        let running: [RunningApp]
        let frontmost: RunningApp?
        let change: WorkspaceChange
        let expected: RunningAppsSnapshot

        var testDescription: String { name }
    }

    nonisolated static let game = RunningApp(pid: 10, bundleID: KnownBundleIDs.gameClient)
    nonisolated static let game2 = RunningApp(pid: 11, bundleID: KnownBundleIDs.gameClient)
    nonisolated static let safariID = "com.apple.Safari"
    nonisolated static let safari = RunningApp(pid: 20, bundleID: safariID)
    nonisolated static let deadGame = RunningApp(pid: 10, bundleID: KnownBundleIDs.gameClient, isTerminated: true)
    nonisolated static let gameID = KnownBundleIDs.gameClient

    nonisolated static let rows: [Row] = [
        Row(
            name: "plain list",
            running: [game, safari],
            frontmost: safari,
            change: .other,
            expected: RunningAppsSnapshot(
                runningBundleIDs: [gameID, safariID],
                frontmostBundleID: safariID,
                frontmostPID: 20,
            ),
        ),
        Row(
            name: "terminated pid still listed and still frontmost is excluded",
            running: [game, game2],
            frontmost: game,
            change: .terminated(pid: 10),
            expected: RunningAppsSnapshot(runningBundleIDs: [gameID], frontmostBundleID: nil),
        ),
        Row(
            name: "activated app overrides a stale frontmost",
            running: [game, safari],
            frontmost: safari,
            change: .activated(game),
            expected: RunningAppsSnapshot(
                runningBundleIDs: [gameID, safariID],
                frontmostBundleID: gameID,
                frontmostPID: 10,
            ),
        ),
        Row(
            name: "activation without an app falls back to frontmost",
            running: [safari],
            frontmost: safari,
            change: .activated(nil),
            expected: RunningAppsSnapshot(runningBundleIDs: [safariID], frontmostBundleID: safariID, frontmostPID: 20),
        ),
        Row(
            name: "isTerminated apps are dropped from the list and from frontmost",
            running: [deadGame, safari],
            frontmost: deadGame,
            change: .other,
            expected: RunningAppsSnapshot(runningBundleIDs: [safariID], frontmostBundleID: nil),
        ),
    ]

    @Test("Snapshot excludes the terminated pid and honours the activated app", arguments: rows)
    func snapshot(row: Row) {
        let sut = RunningAppsSnapshot(running: row.running, frontmost: row.frontmost, change: row.change)

        #expect(sut == row.expected)
    }
}
