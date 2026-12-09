import SebLolUtilsCore

/// `Feature` that records what the host asks of it and shows a scripted presentation.
final class FakeFeature: Feature {

    enum Call: Equatable {

        case launch(FeatureContext)
        case reconcile(FeatureContext)
        case perform(FeatureCommand)
        case shutdown
    }

    let descriptor: FeatureDescriptor
    var onChange: (() -> Void)?
    var presentation = FeaturePresentation()
    var diagnosticLines: [String] = []
    private(set) var calls: [Call] = []
    /// Shared between fakes to check the order across features.
    private let log: FakeFeatureLog?

    var lastContext: FeatureContext? {
        calls.reversed().lazy.compactMap { call -> FeatureContext? in
            switch call {
            case .launch(let context), .reconcile(let context):
                context
            case .perform, .shutdown:
                nil
            }
        }.first
    }

    init(
        _ id: FeatureID,
        title: String? = nil,
        permissions: Set<Permission> = [],
        confirmation: EnableConfirmation? = nil,
        log: FakeFeatureLog? = nil,
    ) {
        descriptor = FeatureDescriptor(
            id: id,
            title: title ?? id.rawValue,
            permissions: permissions,
            enableConfirmation: confirmation,
        )
        self.log = log
    }

    func launch(_ context: FeatureContext) {
        record(.launch(context))
    }

    func reconcile(_ context: FeatureContext) {
        record(.reconcile(context))
    }

    func perform(_ command: FeatureCommand) {
        record(.perform(command))
    }

    func presentation(for context: FeatureContext) -> FeaturePresentation {
        presentation
    }

    func diagnostics() -> [String] {
        diagnosticLines
    }

    func shutdown() {
        record(.shutdown)
    }

    /// The feature's status changed on its own (e.g. a device event).
    func change(to newPresentation: FeaturePresentation) {
        presentation = newPresentation
        onChange?()
    }

    private func record(_ call: Call) {
        calls.append(call)
        log?.append(descriptor.id, call)
    }
}
