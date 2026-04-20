// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "swift-licm-hang-issue",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
    ],
    products: [
        .library(name: "LICMHangIssue", targets: ["LICMHangIssue"]),
    ],
    targets: [
        .target(
            name: "LICMHangIssue",
            path: "Sources/LICMHangIssue"
        ),
    ]
)
