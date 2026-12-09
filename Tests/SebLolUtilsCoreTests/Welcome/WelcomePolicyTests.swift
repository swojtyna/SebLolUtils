import SebLolUtilsCore
import Testing

@Suite("Welcome policy")
struct WelcomePolicyTests {

    @Test(
        "Shown on the first launch only, and every time the app is opened again while it runs",
        arguments: [
            (WelcomeTrigger.launch, false, true),
            (.launch, true, false),
            (.reopened, false, true),
            (.reopened, true, true),
        ] as [(WelcomeTrigger, Bool, Bool)],
    )
    func table(trigger: WelcomeTrigger, hasSeen: Bool, expected: Bool) {
        #expect(WelcomePolicy.shouldShow(trigger, hasSeenWelcome: hasSeen) == expected)
    }
}
