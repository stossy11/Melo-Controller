// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

var target: Target
var dependencies: [Package.Dependency]

if (Context.environment["TARGET_OS_ANDROID"] ?? "0") != "0" {
dependencies = [
    .package(url: "https://github.com/skiptools/skip.git", from: "1.9.24"),
    .package(url: "https://github.com/skiptools/skip-fuse-ui.git", from: "1.20.0"),
]

target = .target(
    name: "Melo_Controller",
    dependencies: [
        .product(name: "SkipFuseUI", package: "skip-fuse-ui"),
    ],
    path: "Sources/Melo-Controller",
    plugins: [.plugin(name: "skipstone", package: "skip")]
)

} else {
dependencies = []

target = .target(
    name: "Melo_Controller",
    path: "Sources/Melo-Controller",
    exclude: ["Skip/skip.yml"]
)
}

let package = Package(
    name: "Melo-Controller",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(
            name: "Melo-Controller",
            targets: ["Melo_Controller"]
        ),
    ],
    dependencies: dependencies,
    targets: [
        target
    ]
)
