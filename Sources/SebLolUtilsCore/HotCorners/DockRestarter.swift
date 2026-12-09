/// Quits the Dock so launchd starts it again and it reads its preferences. The screen flickers once.
@MainActor
public protocol DockRestarter: AnyObject {

    func restartDock()
}
