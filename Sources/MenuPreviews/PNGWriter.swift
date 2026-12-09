import AppKit
import SwiftUI

/// Renders a SwiftUI view offscreen at 2x in the light appearance and writes it as PNG.
enum PNGWriter {

    enum Failure: Error {

        case render(String)
        case encode(String)
    }

    static func write(_ view: some View, to url: URL) throws {
        let renderer = ImageRenderer(content: view.environment(\.colorScheme, .light))
        renderer.scale = 2
        guard let image = renderer.cgImage else {
            throw Failure.render(url.lastPathComponent)
        }
        guard let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            throw Failure.encode(url.lastPathComponent)
        }
        try data.write(to: url, options: .atomic)
    }
}
