// swift-tools-version: 6.2
import PackageDescription

let coreSettings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let mainActorSettings: [SwiftSetting] = coreSettings + [
    .defaultIsolation(MainActor.self),
]

let package = Package(
    name: "SebLolUtils",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "SebLolUtils", targets: ["SebLolUtils"]),
    ],
    targets: [
        // Pure logic and ports. Foundation only (lint rules core_imports_foundation_only, no_process_in_core).
        .target(
            name: "SebLolUtilsCore",
            swiftSettings: coreSettings,
        ),
        // Thin adapters over IOKit, AppKit, ServiceManagement, os. No decisions.
        .target(
            name: "SebLolUtilsSystem",
            dependencies: ["SebLolUtilsCore"],
            swiftSettings: mainActorSettings,
        ),
        // @main SwiftUI app: composition root and MenuBarExtra.
        .executableTarget(
            name: "SebLolUtils",
            dependencies: ["SebLolUtilsCore", "SebLolUtilsSystem"],
            swiftSettings: mainActorSettings,
        ),
        .testTarget(
            name: "SebLolUtilsCoreTests",
            dependencies: ["SebLolUtilsCore"],
            swiftSettings: mainActorSettings,
        ),
        .testTarget(
            name: "SebLolUtilsSystemTests",
            dependencies: ["SebLolUtilsCore", "SebLolUtilsSystem"],
            swiftSettings: mainActorSettings,
        ),
    ],
)
