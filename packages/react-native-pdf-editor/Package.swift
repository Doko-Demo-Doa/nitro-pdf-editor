// swift-tools-version: 6.4

import Foundation
import PackageDescription

// React Native autolinking places this package next to NitroModules
// (build/generated/autolinking/libs/{NitroModules,PdfEditor}). Any other host
// declares its own Nitro Modules dependency and compiles these sources itself.
let packageDirectory = URL(fileURLWithPath: Context.packageDirectory)
let reactNative = FileManager.default.fileExists(
  atPath: packageDirectory.deletingLastPathComponent()
    .appendingPathComponent("NitroModules/Package.swift").path)

let generated = "nitrogen/generated"
let headerPaths = [
  "cpp",
  "\(generated)/shared/c++",
  "\(generated)/shared/c++/include",
  "\(generated)/apple/c++",
  "\(generated)/apple/c++/include",
]

// Target path is the package root, so SwiftPM would otherwise scan these for resources.
let nonNativeDirectories = [
  "android", "build", "lib", "node_modules", "src", "ios",
  "nitrogen/generated/android", "nitrogen/generated/shared/javascript",
  "nitrogen/generated/apple/swift",
].filter { FileManager.default.fileExists(atPath: packageDirectory.appendingPathComponent($0).path) }

let package = Package(
  name: "PdfEditor",
  platforms: [.iOS(.v16), .macOS(.v13)],
  products: [
    .library(name: "PdfEditor", targets: ["PdfEditor"])
  ],
  dependencies: reactNative ? [.package(name: "NitroModules", path: "../NitroModules")] : [],
  targets: [
    .binaryTarget(
      name: "PoDoFo",
      url: "https://github.com/Doko-Demo-Doa/podofo/releases/download/v0.1.4/PoDoFo-0.1.4.xcframework.zip",
      checksum: "70cea74927979398f455566a2c6ad65a11f05f985328cf4980e47ee7d8fcbe25"
    ),
    .target(
      name: "PdfEditor",
      dependencies: [
        .target(name: "PoDoFo")
      ] + (reactNative ? [.product(name: "NitroModules", package: "NitroModules")] : []),
      path: ".",
      exclude: ["\(generated)/apple/c++/include/module.modulemap"] + nonNativeDirectories,
      sources: [
        "cpp",
        "\(generated)/shared/c++",
        "\(generated)/apple/c++",
        "\(generated)/apple/PdfEditorAutolinking.cpp",
      ] + (reactNative ? ["\(generated)/apple/PdfEditorAutolinking.mm"] : []),
      publicHeadersPath: "\(generated)/apple/c++/include",
      cxxSettings: headerPaths.map { .headerSearchPath($0) } + [
        .define("DEBUG", .when(configuration: .debug)),
        .define("NDEBUG", .when(configuration: .release)),
        .disableWarning("nullability-extension"),
      ],
      linkerSettings: [
        .linkedFramework("CoreGraphics"),
        .linkedFramework("ImageIO"),
      ]
    ),
  ],
  cxxLanguageStandard: .cxx20
)
