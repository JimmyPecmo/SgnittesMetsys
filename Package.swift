// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SgnittesMetsys",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "SgnittesMetsys", targets: ["SgnittesMetsys"])],
    targets: [.executableTarget(name: "SgnittesMetsys")],
    swiftLanguageModes: [.v5]
)
