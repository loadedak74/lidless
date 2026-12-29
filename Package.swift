// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "LIDLESS", platforms: [.macOS(.v14)], targets: [
  .target(name: "Core"),
  .executableTarget(name: "LIDLESS", dependencies: ["Core"]),
  .executableTarget(name: "Restore", dependencies: ["Core"])
])
