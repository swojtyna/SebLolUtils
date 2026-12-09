import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("UserDefaults shortcut group store")
struct UserDefaultsShortcutGroupStoreTests {

    private let suiteName = "io.github.swojtyna.SebLolUtils.tests.\(UUID().uuidString)"

    @Test("Every group is blocked by default; a choice persists across instances")
    func defaultsAndPersistence() throws {
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let writer = UserDefaultsShortcutGroupStore(defaults: defaults)

        #expect(ShortcutGroup.allCases.allSatisfy(writer.isBlocked))

        writer.setBlocked(false, for: .spotlight)
        let sut = UserDefaultsShortcutGroupStore(defaults: defaults)

        #expect(!sut.isBlocked(.spotlight))
        #expect(sut.isBlocked(.spaces))
    }
}
