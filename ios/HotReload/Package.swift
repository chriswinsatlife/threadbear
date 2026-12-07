// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ThreadbearHotReload",
    platforms: [.iOS(.v15)],
    products: [.library(name: "ThreadbearHotReload", type: .dynamic, targets: ["ThreadbearHotReload"])],
    dependencies: [
        .package(url: "https://github.com/johnno1962/InjectionLite", from: "3.0.4"),
    ],
    targets: [
        .target(name: "ThreadbearHotReloadBoot"),
        .target(name: "ThreadbearHotReload", dependencies: [
            "ThreadbearHotReloadBoot",
            .product(name: "InjectionLite", package: "InjectionLite"),
        ]),
    ],
    swiftLanguageVersions: [.v5]
)
