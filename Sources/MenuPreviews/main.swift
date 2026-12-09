// Dev-only: renders the menu for representative states, the welcome window and the menu bar icons into PNGs for the
// README.
// Not part of SebLolUtils.app. Usage: swift run MenuPreviews [output directory, default docs/images]
import Foundation

let arguments = CommandLine.arguments.dropFirst()
let directory = URL(fileURLWithPath: arguments.first ?? "docs/images", isDirectory: true)
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

for scenario in PreviewScenario.all {
    let url = directory.appendingPathComponent("\(scenario.fileName).png")
    try PNGWriter.write(PreviewCanvas(scenario: scenario), to: url)
    FileHandle.standardOutput.write(Data("wrote \(url.path)\n".utf8))
}

let iconsURL = directory.appendingPathComponent("menu-bar-icons.png")
try PNGWriter.write(IconSheetView(), to: iconsURL)
FileHandle.standardOutput.write(Data("wrote \(iconsURL.path)\n".utf8))

let welcomeURL = directory.appendingPathComponent("welcome.png")
try PNGWriter.write(WelcomeCanvas(), to: welcomeURL)
FileHandle.standardOutput.write(Data("wrote \(welcomeURL.path)\n".utf8))
