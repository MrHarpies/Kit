// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "Kit",
    platforms: [.iOS("26.0")],
    products: [
        .iOSApplication(
            name: "Kit",
            targets: ["Kit"],
            bundleIdentifier: "local.utility.kit",
            displayVersion: "1.4",
            bundleVersion: "5",
            appIcon: .placeholder(icon: .star),
            accentColor: .presetColor(.blue),
            supportedDeviceFamilies: [.pad, .phone],
            supportedInterfaceOrientations: [
                .portrait, .landscapeLeft, .landscapeRight,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ],
            capabilities: [.camera(purposeString: "Kit scannt Dokumente und Barcodes und misst Farben auf deinem Gerät.")],
            additionalInfoPlistContentFilePath: "ModulePrivacy.plist"
        )
    ],
    targets: [.executableTarget(name: "Kit", path: "Sources/Kit")]
)
