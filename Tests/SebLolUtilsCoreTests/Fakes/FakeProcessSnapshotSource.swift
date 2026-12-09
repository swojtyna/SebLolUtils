import SebLolUtilsCore

final class FakeProcessSnapshotSource: ProcessSnapshotSource {

    var current: ProcessSnapshot

    init(_ current: ProcessSnapshot = ProcessSnapshot()) {
        self.current = current
    }

    func snapshot() -> ProcessSnapshot {
        current
    }
}
