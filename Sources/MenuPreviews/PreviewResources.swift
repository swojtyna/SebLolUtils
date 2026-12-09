import Foundation

/// Repository files the previews draw, relative to the repository root (`scripts/render-previews.sh` runs there).
enum PreviewResources {

    /// The menu bar PNGs that `scripts/bundle.sh` copies into the .app.
    static let menuBarIcons = URL(fileURLWithPath: "Resources/MenuBar", isDirectory: true)
}
