// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "GodotGoogleSignInIOS",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        // Dynamic so xcodebuild emits a standalone framework (PackageFrameworks/)
        // that build.sh wraps into the xcframework Godot embeds on iOS export.
        .library(name: "GodotGoogleSignInIOS", type: .dynamic, targets: ["GodotGoogleSignInIOS"]),
    ],
    dependencies: [
        // Pinned to the exact revision YofiAsi/gd-apple pins (see its Package.resolved)
        // so both GDExtensions in the game are built against the same SwiftGodot and a
        // single known-good Xcode toolchain covers both. NOTE: SwiftGodot at this
        // revision declares swift-tools-version 6.3 — building requires Xcode 26.1+.
        .package(url: "https://github.com/migueldeicaza/SwiftGodot", revision: "8122086c57b803c11ec5d01faf1f2449583cd374"),
        // signIn(withPresenting:hint:additionalScopes:nonce:completion:) — the nonce
        // parameter this plugin depends on — first shipped in the 9.x releases.
        .package(url: "https://github.com/google/GoogleSignIn-iOS", from: "9.0.0"),
    ],
    targets: [
        .target(
            name: "GodotGoogleSignInIOS",
            dependencies: [
                .product(name: "SwiftGodot", package: "SwiftGodot"),
                // iOS-only: the target still compiles for macOS (SwiftGodot needs a
                // host build during resolution) via the #if os(iOS) guards in source.
                .product(name: "GoogleSignIn", package: "GoogleSignIn-iOS", condition: .when(platforms: [.iOS])),
            ],
            swiftSettings: [
                // Swift 5 language mode: GIDSignIn's completion-handler API predates
                // strict concurrency and trips Swift 6 sendability checking.
                .swiftLanguageMode(.v5)
            ]
        ),
    ]
)
