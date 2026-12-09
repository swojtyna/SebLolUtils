import SebLolUtilsCore

/// Every double a `HotCornersFeature` needs, plus shorthands for settings and contexts.
@MainActor
struct HotCornersFakes {

    static let missionControl = HotCornerSetting(action: 2, modifier: 0)
    static let noAction = HotCornerSetting(action: 1, modifier: 0)
    static let inGame = FeatureContext(league: LeagueState(match: .frontmost, isClientOpen: true), isEnabled: true)
    static let inBackground = FeatureContext(
        league: LeagueState(match: .background, isClientOpen: true),
        isEnabled: true,
    )
    /// The League client is open (lobby, champ select, after a match), no match client.
    static let lobby = FeatureContext(league: LeagueState(match: .notRunning, isClientOpen: true), isEnabled: true)
    /// Both League processes have exited.
    static let gameOver = FeatureContext(league: LeagueState(match: .notRunning, isClientOpen: false), isEnabled: true)

    let corners: FakeHotCornerService
    let dock = SpyDockRestarter()
    let journal: FakeHotCornersJournal
    let termination = SpyTerminationGuard()
    let logger = SpyLogSink()

    init(_ current: [HotCorner: HotCornerSetting] = [:], stored: JournalLoadResult<HotCornersRecord> = .none) {
        corners = FakeHotCornerService(current)
        journal = FakeHotCornersJournal(stored: stored)
    }

    // MARK: - Public

    var environment: HotCornersEnvironment {
        HotCornersEnvironment(
            corners: corners,
            dock: dock,
            journal: journal,
            termination: termination,
            logger: logger,
            bootSessionID: "boot-now",
        )
    }

    var journaled: [HotCornerOriginal]? {
        guard case .record(let record) = journal.stored else {
            return nil
        }
        return record.originals
    }

    static func record(
        _ originals: [HotCornerOriginal],
        boot: String = "boot-earlier",
    ) -> JournalLoadResult<HotCornersRecord> {
        .record(HotCornersRecord(bootSessionID: boot, originals: originals))
    }
}
