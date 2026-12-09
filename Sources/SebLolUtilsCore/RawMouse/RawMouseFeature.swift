/// Raw Mouse as a `Feature`: an adapter that maps the host's context onto the existing `RawMouseController`, which
/// keeps its own system events and termination lease (children of the host's fan-outs) and its tests unchanged.
@MainActor
public final class RawMouseFeature: Feature {

    // MARK: - Properties

    public let descriptor = FeatureDescriptor(
        id: .rawMouse,
        title: RawMouseMenuText.title,
        offSubtitle: RawMouseMenuText.offSubtitle,
    )
    public var onChange: (() -> Void)?

    private let controller: RawMouseController
    private let devices: any PointerDeviceService
    private var isEnabled = false

    // MARK: - Lifecycle

    /// - Parameter devices: the same service the controller uses; read for diagnostics only.
    public init(controller: RawMouseController, devices: any PointerDeviceService) {
        self.controller = controller
        self.devices = devices
    }

    // MARK: - Feature

    /// Inputs first (the controller writes nothing before its launch), so a recovered session the context still
    /// wants is adopted instead of restored and reapplied.
    public func launch(_ context: FeatureContext) {
        controller.onChange = { [weak self] in self?.onChange?() }
        apply(context)
        controller.launch()
    }

    public func reconcile(_ context: FeatureContext) {
        if !apply(context) {
            controller.gameChanged()
        }
    }

    public func perform(_ command: FeatureCommand) {
        switch command {
        case .retry:
            controller.retry()
        case .restoreNow:
            controller.restoreNow()
        case .clearNotice:
            controller.clearRecoveryNotice()
        }
    }

    public func presentation(for context: FeatureContext) -> FeaturePresentation {
        RawMouseMenuText.presentation(
            isEnabled: context.isEnabled,
            status: controller.status,
            notice: controller.recoveryNotice,
            league: context.league,
        )
    }

    public func diagnostics() -> [String] {
        let readings = devices.currentDevices().map {
            DeviceReading(device: $0, acceleration: devices.acceleration(of: $0.id))
        }
        return RawMouseDiagnostics(
            isEnabled: isEnabled,
            status: controller.status,
            notice: controller.recoveryNotice,
            systemAcceleration: devices.systemAcceleration(),
            devices: readings,
        ).lines
    }

    public func shutdown() {
        controller.shutdown()
    }
}

// MARK: - Private

private extension RawMouseFeature {

    /// Passes changed inputs on; each setter reconciles. Returns false when nothing changed.
    @discardableResult
    func apply(_ context: FeatureContext) -> Bool {
        var changed = false
        if context.policy != controller.policy {
            controller.setPolicy(context.policy)
            changed = true
        }
        if context.isEnabled != isEnabled {
            isEnabled = context.isEnabled
            controller.setEnabled(isEnabled)
            changed = true
        }
        return changed
    }
}
