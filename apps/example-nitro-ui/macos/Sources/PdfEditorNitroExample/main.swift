import AppKit
import Foundation
import NitroUIApp

@MainActor
final class AppDelegate: NitroUIAppDelegate {
  override var windowTitle: String { "PdfEditorNitroExample" }
  override var defaultContentSize: CGSize { CGSize(width: 960, height: 640) }

  override func registerAppModules() {
    nitroUIRegisterAppModules()
  }

  override func applicationDidFinishLaunching(_ notification: Notification) {
    #if DEBUG
      registerDevLoader()
    #endif
    super.applicationDidFinishLaunching(notification)
    NSApp.activate(ignoringOtherApps: true)
  }
}

@main
struct PdfEditorNitroExampleMain {
  @MainActor
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let delegate = AppDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) {
      app.run()
    }
  }
}
