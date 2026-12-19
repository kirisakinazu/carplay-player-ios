// swift-tools-version: 5.9
import PackageDescription

// xtool 相容寫法：app 是 .library product，xtool 將它打包成 iOS app bundle。
let package = Package(
    name: "CarPlayPlayer",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "CarPlayPlayer", targets: ["CarPlayPlayer"])
    ],
    targets: [
        .target(name: "CarPlayPlayer")
    ]
)
