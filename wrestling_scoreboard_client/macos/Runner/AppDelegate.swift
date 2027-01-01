import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  // CUSTOM: The window is created in Dart, which requires an engine without an implicit view.
  // Keep this when recreating the platform folder, and comment out the native window of the template
  // in MainFlutterWindow.swift and MainMenu.xib (window and mainFlutterWindow outlet).
  // Based on the example of Flutter:
  // https://github.com/flutter/flutter/blob/493b58a7f990b9f69491a0116208c713946ece77/examples/multiple_windows/macos/Runner/AppDelegate.swift#L14-L19
  // Template: https://github.com/flutter/flutter/blob/493b58a7f990b9f69491a0116208c713946ece77/packages/flutter_tools/templates/app/macos.tmpl/Runner/AppDelegate.swift#L5-L13
  var engine: FlutterEngine?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    let engine = FlutterEngine(name: "main", project: nil)
    self.engine = engine
    // Not part of the example, usually called in MainFlutterWindow.swift.
    RegisterGeneratedPlugins(registry: engine)
    engine.run(withEntrypoint: nil)
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
