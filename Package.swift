// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "GraphQL",
    platforms: [.macOS(.v10_15), .iOS(.v13), .tvOS(.v13), .watchOS(.v6)],
    products: [
        .library(name: "GraphQL", targets: ["GraphQL"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-collections", .upToNextMajor(from: "1.0.0"))
    ],
    targets: [
        .target(
            name: "GraphQL",
            dependencies: [
                .product(name: "OrderedCollections", package: "swift-collections")
            ],
            swiftSettings: [
                // WASI: Map/AnyCoder.swift and Map/MapCoder.swift `import CoreFoundation`
                // directly, which makes Clang (re)build the CoreFoundation module in this
                // target's context. CoreFoundation.h pulls in <signal.h> and <sys/mman.h>,
                // which wasi-libc gates behind opt-in emulation macros — without them the
                // module fails to build ("wasm lacks signal support" / "WASI lacks mmap").
                // Pass the macros to the Clang importer so CoreFoundation builds for wasm.
                // No effect on Apple/Linux (Foundation already supplies CoreFoundation there).
                .unsafeFlags(
                    ["-Xcc", "-D_WASI_EMULATED_SIGNAL", "-Xcc", "-D_WASI_EMULATED_MMAN"],
                    .when(platforms: [.wasi])
                ),
            ],
            linkerSettings: [
                // Link the wasi-libc emulation shims that the above macros opt into.
                .linkedLibrary("wasi-emulated-signal", .when(platforms: [.wasi])),
                .linkedLibrary("wasi-emulated-mman", .when(platforms: [.wasi])),
            ]
        ),
        .testTarget(
            name: "GraphQLTests",
            dependencies: ["GraphQL"],
            resources: [
                .copy("LanguageTests/kitchen-sink.graphql"),
                .copy("LanguageTests/schema-kitchen-sink.graphql"),
            ]
        ),
    ],
    swiftLanguageVersions: [.v5, .version("6")]
)
