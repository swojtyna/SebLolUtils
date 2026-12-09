import Foundation
import SebLolUtilsCore
import SebLolUtilsSystem
import Testing

@Suite("UserDefaults settings store")
struct UserDefaultsSettingsStoreTests {

    // MARK: - Properties

    private let suiteName = "io.github.swojtyna.SebLolUtils.tests.\(UUID().uuidString)"

    // MARK: - Tests

    @Test("Empty domain means every default: features off, login off, frontmost policy")
    func defaults() throws {
        let sut = try makeSUT()

        #expect(FeatureID.allCases.allSatisfy { !sut.isEnabled($0) })
        #expect(!sut.launchAtLogin)
        #expect(sut.activationPolicy == .whileFrontmost)
        #expect(!sut.hasSeenWelcome)
        cleanUp()
    }

    @Test("Values persist across store instances on the same suite")
    func persists() throws {
        let writer = try makeSUT()
        writer.setEnabled(true, for: .rawMouse)
        writer.setConfirmed(.cursorRestore)
        writer.launchAtLogin = true
        writer.activationPolicy = .whileRunning
        writer.hasSeenWelcome = true

        let sut = try makeSUT()

        #expect(sut.isEnabled(.rawMouse))
        #expect(sut.hasConfirmed(.cursorRestore))
        #expect(!sut.hasConfirmed(.rawMouse))
        #expect(sut.launchAtLogin)
        #expect(sut.activationPolicy == .whileRunning)
        #expect(sut.hasSeenWelcome)
        cleanUp()
    }

    @Test("An unknown stored policy falls back to frontmost")
    func unknownPolicy() throws {
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.set("sometimes", forKey: "activationPolicy")

        let sut = UserDefaultsSettingsStore(defaults: defaults)

        #expect(sut.activationPolicy == .whileFrontmost)
        cleanUp()
    }
}

// MARK: - Private

private extension UserDefaultsSettingsStoreTests {

    func makeSUT() throws -> UserDefaultsSettingsStore {
        try #require(UserDefaultsSettingsStore(suiteName: suiteName))
    }

    func cleanUp() {
        UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
    }
}
