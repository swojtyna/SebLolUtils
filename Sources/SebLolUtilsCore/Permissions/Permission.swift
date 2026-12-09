/// A macOS privacy permission (TCC) a feature may need. The user grants it in System Settings.
public enum Permission: String, Sendable, CaseIterable {

    case accessibility
    case inputMonitoring
}

// MARK: - Public

public extension Permission {

    /// The name System Settings uses under Privacy & Security.
    var title: String {
        switch self {
        case .accessibility:
            "Accessibility"
        case .inputMonitoring:
            "Input Monitoring"
        }
    }
}
