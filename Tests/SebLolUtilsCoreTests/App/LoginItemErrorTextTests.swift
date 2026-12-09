import SebLolUtilsCore
import Testing

@Suite("Login item error text")
struct LoginItemErrorTextTests {

    @Test(
        "Keeps the first sentence and cuts long text with an ellipsis",
        arguments: [
            ("Operation not permitted", "Operation not permitted"),
            ("  Operation not permitted\n", "Operation not permitted"),
            ("The operation couldn’t be completed. (SMAppServiceErrorDomain error 1.)",
             "The operation couldn’t be completed."),
            (String(repeating: "a", count: 70), String(repeating: "a", count: 59) + "…"),
        ],
    )
    func short(description: String, expected: String) {
        #expect(LoginItemErrorText.short(description) == expected)
    }
}
