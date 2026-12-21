import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var desktopWindowChannel: FlutterMethodChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // 放宽最小窗口尺寸，允许把播放画面自由缩放成小窗
    self.minSize = NSSize(width: 480, height: 320)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // Native channel for desktop window capabilities not covered by
    // bitsdojo_window (always-on-top for the mini player).
    let channel = FlutterMethodChannel(
      name: "com.moon_tv/desktop_window",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let window = self else {
        result(false)
        return
      }
      switch call.method {
      case "setAlwaysOnTop":
        guard let args = call.arguments as? [String: Any],
              let enabled = args["enabled"] as? Bool else {
          result(false)
          return
        }
        window.level = enabled ? .floating : .normal
        result(enabled)
      case "getAlwaysOnTop":
        result(window.level == .floating)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    desktopWindowChannel = channel

    super.awakeFromNib()
  }
}
