// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "TimeBridge",
  platforms: [
    .iOS(.v17),
    .macOS(.v14),
    .tvOS(.v17),
    .visionOS(.v1)
  ],
  products: [
    .executable(name: "TimeBridge", targets: ["TimeBridge"])
  ],
  targets: [
    .executableTarget(
      name: "TimeBridge",
      path: "Sources/TimeBridge"
    )
  ]
)