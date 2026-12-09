@MainActor
public protocol LoginItemService: AnyObject {

    var status: LoginItemStatus { get }

    func register() throws
    func unregister() throws
    func openSystemSettingsLoginItems()
}
