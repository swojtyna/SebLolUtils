import SebLolUtilsCore
@testable import SebLolUtilsSystem
import Testing

@Suite("Running apps snapshot to game state")
struct RunningAppsSnapshotTests {

    @Test(
        "Derives the game state from running and frontmost bundle ids",
        arguments: [
            (Set<String>(), String?.none, GameState.notRunning),
            (["other"], "other", .notRunning),
            (["game"], "other", .background),
            (["game"], nil, .background),
            (["game", "other"], "game", .frontmost),
            ([], "game", .frontmost),
        ] as [(Set<String>, String?, GameState)],
    )
    func gameState(running: Set<String>, frontmost: String?, expected: GameState) {
        let sut = RunningAppsSnapshot(runningBundleIDs: running, frontmostBundleID: frontmost)

        #expect(sut.gameState(of: "game") == expected)
    }
}
