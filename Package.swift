// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VoiceTypeTextDelivery",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "VoiceTypeTextDelivery", targets: ["VoiceTypeTextDelivery"]),
        .executable(name: "delivery-demo", targets: ["DeliveryDemo"]),
    ],
    targets: [
        .target(name: "VoiceTypeTextDelivery"),
        .executableTarget(name: "DeliveryDemo", dependencies: ["VoiceTypeTextDelivery"]),
        .testTarget(name: "VoiceTypeTextDeliveryTests", dependencies: ["VoiceTypeTextDelivery"]),
    ]
)
