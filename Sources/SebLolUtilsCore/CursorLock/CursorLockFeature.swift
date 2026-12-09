/// Cursor Lock in Game (ADR-015): while the match is frontmost, a listen-only event tap warps the cursor back to the
/// lock area's edge whenever it leaves. Level-triggered like `RawMouseController` (ADR-003): every input change runs
/// `update()`, which starts or stops the tap and pushes the clamp (or nil) only when it changed.
/// Leaves no system state behind (the cursor is never detached), so there is no journal and nothing to recover.
@MainActor
public final class CursorLockFeature: Feature {

    nonisolated public static let pollInterval: Double = 0.5

    // MARK: - Properties

    public let descriptor = CursorLockMenuText.descriptor
    public var onChange: (() -> Void)?
    public private(set) var status: CursorLockStatus = .off

    private let environment: CursorLockEnvironment
    private var context = FeatureContext()
    private var setting = LockAreaSetting.gameWindow
    private var window: DetectedWindow?
    /// The process `window` belongs to: a window missing from one poll keeps its last known bounds for that process.
    private var windowPID: Int32?
    private var displays: [LockDisplay] = []
    private var area: LockArea?
    private var pushedClamp: LockClamp?
    private var isDeferred = false
    private var didTapFail = false
    private var notice: String?

    // MARK: - Lifecycle

    public init(environment: CursorLockEnvironment) {
        self.environment = environment
    }

    // MARK: - Feature

    public func launch(_ context: FeatureContext) {
        environment.tap.onEvent = { [weak self] event in self?.handle(event) }
        environment.windows.onDisplaysChanged = { [weak self] in self?.inputsChanged() }
        setting = environment.store.load().sanitized
        displays = environment.windows.displays()
        reconcile(context)
    }

    public func reconcile(_ context: FeatureContext) {
        self.context = context
        update()
    }

    public func perform(_ command: FeatureCommand) {
        switch command {
        case .retry:
            didTapFail = false
            inputsChanged()
        case .clearNotice:
            notice = nil
            onChange?()
        case .toggleOption(let id):
            choose(id)
        case .restoreNow:
            break
        }
    }

    public func presentation(for context: FeatureContext) -> FeaturePresentation {
        CursorLockMenuText.presentation(
            context: context,
            status: status,
            setting: setting,
            gameDisplay: area?.display ?? window.flatMap {
                LockAreaResolver.display(containing: $0.frame.center, in: displays)
            },
            notice: notice,
            isEdgeInsetOn: environment.store.isEdgeInsetOn,
        )
    }

    public func diagnostics() -> [String] {
        CursorLockDiagnostics(
            isEnabled: context.isEnabled,
            status: status,
            setting: setting,
            window: window,
            displayCount: displays.count,
            isTapRunning: environment.tap.isRunning,
        ).lines
    }

    public func shutdown() {
        context.isTerminating = true
        release()
        status = .off
    }
}

// MARK: - Private

private extension CursorLockFeature {

    enum Text {

        static let layoutChanged = "Displays changed · Cursor Lock area is the game window again"
    }

    func inputsChanged() {
        update()
        onChange?()
    }

    func handle(_ event: EdgeGuardTapEvent) {
        switch event {
        case .disabled:
            environment.tap.revive()
        case .leftMouseUp:
            if isDeferred {
                inputsChanged()
            }
        }
    }

    func tick() {
        environment.tap.revive()
        inputsChanged()
    }

    func update() {
        guard context.isDesiredWhileFrontmost else {
            release()
            status = idleStatus
            return
        }
        if !environment.timer.isRunning {
            environment.timer.start(every: Self.pollInterval) { [weak self] in self?.tick() }
        }
        startTapIfNeeded()
        refreshWorld()
        area = LockAreaResolver.resolve(setting, window: window, displays: displays)
        push(desiredClamp())
        status = activeStatus
    }

    var idleStatus: CursorLockStatus {
        if !context.isEnabled {
            return .off
        }
        return context.hasPermissions ? .waitingForGame : .needsPermission
    }

    var activeStatus: CursorLockStatus {
        if didTapFail {
            return .tapFailed
        }
        guard let area else {
            return .noWindow
        }
        return isDeferred ? .deferred : .locked(area)
    }

    /// Retried on every poll; only the first failure in a row is logged.
    func startTapIfNeeded() {
        guard !environment.tap.isRunning else {
            return
        }
        let started = environment.tap.start()
        if !started, !didTapFail {
            environment.logger.log(.error, "Cursor Lock: event tap refused")
        }
        didTapFail = !started
    }

    /// Displays, the game window (or its last known bounds), and the "revert to auto" rule for an area made for another display layout.
    func refreshWorld() {
        displays = environment.windows.displays()
        let pid = environment.windows.gamePID()
        let found = GameWindowSelection.select(entries: environment.windows.windows(), gamePID: pid, displays: displays)
        if found != nil || pid != windowPID {
            window = found
            windowPID = pid
        }
        if setting.isStale(for: displays) {
            setting = .gameWindow
            environment.store.save(setting)
            notice = Text.layoutChanged
        }
    }

    /// The area's clamp, unless the tap is down or a press that started outside is still held.
    func desiredClamp() -> LockClamp? {
        guard !didTapFail, let clamp = area.map(clamp(for:)) else {
            isDeferred = false
            return nil
        }
        if pushedClamp == nil, let cursor = environment.cursor.location {
            isDeferred = LockGeometry.shouldDefer(
                isDeferred: isDeferred,
                isButtonDown: environment.cursor.isLeftButtonDown,
                cursor: cursor,
                clamp: clamp,
            )
        }
        return isDeferred ? nil : clamp
    }

    /// Sends the clamp only on change; a new or changed area pulls a cursor that is already outside in once.
    func push(_ clamp: LockClamp?) {
        guard clamp != pushedClamp else {
            return
        }
        environment.tap.setClamp(clamp)
        pushedClamp = clamp
        if let clamp, let cursor = environment.cursor.location, let corrected = clamp.correction(for: cursor) {
            environment.cursor.warp(to: corrected)
        }
    }

    func release() {
        push(nil)
        isDeferred = false
        didTapFail = false
        if environment.tap.isRunning {
            environment.tap.stop()
        }
        if environment.timer.isRunning {
            environment.timer.stop()
        }
    }

    /// The area's clamp, pulled off the top and shared display edges when the edge inset option is on.
    func clamp(for area: LockArea) -> LockClamp {
        guard environment.store.isEdgeInsetOn, let display = area.display else {
            return area.clamp
        }
        return LockEdgeInset.apply(to: area.clamp, on: display, displays: displays)
    }

    func choose(_ id: String) {
        if id == CursorLockMenuText.edgeInsetOptionID {
            environment.store.isEdgeInsetOn.toggle()
            inputsChanged()
            return
        }
        guard let preset = LockAreaPreset(id: id) else {
            return
        }
        if let chosen = preset.setting ?? askCustom() {
            setting = chosen
            environment.store.save(chosen)
        }
        inputsChanged()
    }

    func askCustom() -> LockAreaSetting? {
        let current = displays.isEmpty ? environment.windows.displays() : displays
        let draft = CustomAreaDraft.initial(area: area, setting: setting, displays: current)
        return environment.prompt.ask(draft).map { request in
            LockAreaSetting(
                kind: .size(width: request.size.width, height: request.size.height, anchor: request.anchor),
                displayID: request.displayID,
                layout: DisplayLayout.fingerprint(current),
            )
        }
    }
}
