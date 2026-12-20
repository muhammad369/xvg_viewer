import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func application(_ application: NSApplication, open urls: [URL]) {
    FileActivation.shared.open(urls.filter { $0.isFileURL }.map { $0.path })
    mainFlutterWindow?.deminiaturize(nil)
    mainFlutterWindow?.makeKeyAndOrderFront(nil)
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}

final class FileActivation {
  static let shared = FileActivation()
  private var pending: [String] = []
  private var channel: FlutterMethodChannel?
  private var ready = false

  func attach(to messenger: FlutterBinaryMessenger) {
    let files = FlutterMethodChannel(name: "xvg_viewer/files", binaryMessenger: messenger)
    channel = files
    files.setMethodCallHandler { [weak self] call, result in
      guard let self = self, call.method == "ready" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.ready = true
      self.flush()
      result(nil)
    }
  }

  func open(_ paths: [String]) {
    pending.append(contentsOf: paths)
    flush()
  }

  private func flush() {
    guard ready, !pending.isEmpty, let channel = channel else { return }
    channel.invokeMethod("open", arguments: pending)
    pending.removeAll()
  }
}
