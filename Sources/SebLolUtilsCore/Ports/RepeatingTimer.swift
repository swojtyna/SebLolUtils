import Foundation

@MainActor
public protocol RepeatingTimer: AnyObject {

    var isRunning: Bool { get }

    func start(every interval: TimeInterval, _ tick: @escaping @MainActor () -> Void)
    func stop()
}
