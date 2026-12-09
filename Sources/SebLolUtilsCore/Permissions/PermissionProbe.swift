/// What one process read for one permission (System adapter, .ai/research/permissions.md). macOS answers these reads
/// once per process: the HID access check keeps its first answer for the life of the process, so a grant made in System
/// Settings while the app runs is invisible to the app's own reads. A fresh process reads the truth: the app runs a copy
/// of itself with `commandLineFlag`, which prints one `line` per permission and exits.
public enum PermissionProbe: Equatable, Sendable {

    /// `AXIsProcessTrusted()` and the HID access check for posting events. Posting a key is checked as
    /// PostEvent, which macOS resolves through the Accessibility list the user switches on.
    case accessibility(isProcessTrusted: Bool, postEventAccess: TCCAccess)
    /// The HID access check for listening to events.
    case inputMonitoring(listenEventAccess: TCCAccess)
}

// MARK: - Lifecycle

public extension PermissionProbe {

    /// Parses one `line`; nil for anything else.
    init?(line: String) {
        let words = line.split(separator: " ").map(String.init)
        let values = Self.values(in: words.dropFirst())
        switch words.first.flatMap(Permission.init(rawValue:)) {
        case .accessibility:
            guard let trusted = values["trusted"].flatMap(Bool.init),
                  let postEvent = values["postEvent"].flatMap(TCCAccess.init(rawValue:))
            else {
                return nil
            }
            self = .accessibility(isProcessTrusted: trusted, postEventAccess: postEvent)
        case .inputMonitoring:
            guard let listenEvent = values["listenEvent"].flatMap(TCCAccess.init(rawValue:)) else {
                return nil
            }
            self = .inputMonitoring(listenEventAccess: listenEvent)
        case nil:
            return nil
        }
    }
}

// MARK: - Private

private extension PermissionProbe {

    /// "key=value" words as a dictionary; other words are skipped.
    static func values(in words: ArraySlice<String>) -> [String: String] {
        Dictionary(
            words.compactMap { word -> (String, String)? in
                let parts = word.split(separator: "=", maxSplits: 1).map(String.init)
                return parts.count == 2 ? (parts[0], parts[1]) : nil
            },
            uniquingKeysWith: { first, _ in first },
        )
    }
}

// MARK: - Public

public extension PermissionProbe {

    /// Run the app's executable with this argument to get one `line` per permission on stdout.
    static let commandLineFlag = "--check-permissions"

    var permission: Permission {
        switch self {
        case .accessibility:
            .accessibility
        case .inputMonitoring:
            .inputMonitoring
        }
    }

    /// Accessibility counts only when both reads agree (LinearMouse does the same): `AXIsProcessTrusted` can keep a
    /// stale grant, and posting is what the feature does. No entry while neither read knows the app.
    var access: TCCAccess {
        switch self {
        case let .accessibility(isProcessTrusted, postEventAccess):
            switch (isProcessTrusted, postEventAccess) {
            case (true, .granted):
                .granted
            case (false, .unknown):
                .unknown
            default:
                .denied
            }
        case let .inputMonitoring(listenEventAccess):
            listenEventAccess
        }
    }

    /// The `commandLineFlag` output format, one permission per line.
    var line: String {
        switch self {
        case let .accessibility(isProcessTrusted, postEventAccess):
            "\(permission.rawValue) trusted=\(isProcessTrusted) postEvent=\(postEventAccess.rawValue)"
        case let .inputMonitoring(listenEventAccess):
            "\(permission.rawValue) listenEvent=\(listenEventAccess.rawValue)"
        }
    }

    /// The raw answers for Copy Diagnostic Info.
    var diagnosticText: String {
        switch self {
        case let .accessibility(isProcessTrusted, postEventAccess):
            "AXIsProcessTrusted=\(isProcessTrusted), HIDCheckAccess(PostEvent)=\(postEventAccess.rawValue)"
        case let .inputMonitoring(listenEventAccess):
            "HIDCheckAccess(ListenEvent)=\(listenEventAccess.rawValue)"
        }
    }
}
