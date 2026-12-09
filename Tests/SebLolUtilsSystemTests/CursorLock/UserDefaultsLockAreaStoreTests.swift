import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("Cursor Lock: lock area store")
struct UserDefaultsLockAreaStoreTests {

    private let suiteName = "io.github.swojtyna.SebLolUtils.tests.\(UUID().uuidString)"

    @Test("Nothing stored: game window, edge inset off")
    func defaults() throws {
        let sut = try makeSUT()

        #expect(sut.load() == .gameWindow)
        #expect(!sut.isEdgeInsetOn)
        cleanUp()
    }

    @Test("A custom area and the edge inset survive a new store instance")
    func persists() throws {
        let setting = LockAreaSetting(
            kind: .size(width: 1600, height: 900, anchor: .offset(x: 10, y: 20)),
            displayID: "UUID-B",
            layout: "B@0,0,1920x1080",
        )
        let writer = try makeSUT()
        writer.save(setting)
        writer.isEdgeInsetOn = true

        let sut = try makeSUT()

        #expect(sut.load() == setting)
        #expect(sut.isEdgeInsetOn)
        cleanUp()
    }

    @Test("Unreadable stored data loads as the game window")
    func corrupt() throws {
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.set(Data("not json".utf8), forKey: UserDefaultsLockAreaStore.areaKey)

        let sut = try makeSUT()

        #expect(sut.load() == .gameWindow)
        cleanUp()
    }
}

// MARK: - Helpers

private extension UserDefaultsLockAreaStoreTests {

    func makeSUT() throws -> UserDefaultsLockAreaStore {
        UserDefaultsLockAreaStore(defaults: try #require(UserDefaults(suiteName: suiteName)))
    }

    func cleanUp() {
        UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
    }
}
