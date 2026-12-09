/// Shared, ordered log of side effects. Pass one instance to several fakes.
final class FakeCallLog {

    private(set) var calls: [FakeCall] = []

    func append(_ call: FakeCall) {
        calls.append(call)
    }
}
