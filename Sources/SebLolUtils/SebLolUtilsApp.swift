import AppKit
import SwiftUI

@main
struct SebLolUtilsApp: App {

    var body: some Scene {
        MenuBarExtra("SebLolUtils", systemImage: "cursorarrow") {
            Text("Raw Mouse in Game: off")
            Divider()
            Button("Quit SebLolUtils") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .menuBarExtraStyle(.menu)
    }
}
