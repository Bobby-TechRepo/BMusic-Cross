import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    FolderAccess.register(with: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}

/// Answers MacFolderAccess in lib/platform/desktop.dart. A sandboxed app may only reopen a
/// folder the user chose earlier through a security-scoped bookmark.
enum FolderAccess {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "bmusic/folder_access", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "musicFolder":
        result(musicFolder())
      case "createBookmark":
        createBookmark(path: call.arguments as? String ?? "", result: result)
      case "resolveBookmark":
        resolveBookmark(text: call.arguments as? String ?? "", result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// The real ~/Music: inside the sandbox, the home directory is the app's own container.
  private static func musicFolder() -> String? {
    guard let user = getpwuid(getuid()), let home = user.pointee.pw_dir else { return nil }
    return String(cString: home) + "/Music"
  }

  private static func createBookmark(path: String, result: FlutterResult) {
    do {
      let data = try URL(fileURLWithPath: path, isDirectory: true).bookmarkData(
        options: [.withSecurityScope],
        includingResourceValuesForKeys: nil, relativeTo: nil)
      result(data.base64EncodedString())
    } catch {
      result(FlutterError(code: "bookmark", message: error.localizedDescription, details: nil))
    }
  }

  /// Access stays open until the app quits, because the library reads files at any time.
  private static func resolveBookmark(text: String, result: FlutterResult) {
    guard let data = Data(base64Encoded: text) else {
      result(nil)
      return
    }
    var stale = false
    guard
      let url = try? URL(
        resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil,
        bookmarkDataIsStale: &stale),
      url.startAccessingSecurityScopedResource()
    else {
      result(nil)
      return
    }
    result(url.path)
  }
}
