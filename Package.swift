// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AnyTimezone",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "AnyTimezone", targets: ["AnyTimezone"])],
    targets: [
        .target(name: "WorldClockCore"),
        .executableTarget(name: "AnyTimezone", dependencies: ["WorldClockCore"]),
        .testTarget(name: "WorldClockCoreTests", dependencies: ["WorldClockCore"]),
        .testTarget(name: "AnyTimezoneTests", dependencies: ["AnyTimezone", "WorldClockCore"])
    ]
)
