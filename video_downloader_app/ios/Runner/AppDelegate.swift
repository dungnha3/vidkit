import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var secureModeEnabled = false
  private let privacyShieldTag = 934_771

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()

    FlutterMethodChannel(
      name: "com.videodowload.app/security",
      binaryMessenger: messenger
    ).setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(FlutterError(code: "UNAVAILABLE", message: nil, details: nil)) }
      switch call.method {
      case "enableSecureMode":
        self.secureModeEnabled = true
        self.updatePrivacyShield()
        result(nil)
      case "disableSecureMode":
        self.secureModeEnabled = false
        self.removePrivacyShield()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    FlutterMethodChannel(
      name: "com.videodowload.app/storage",
      binaryMessenger: messenger
    ).setMethodCallHandler { call, result in
      guard call.method == "getFreeBytes",
            let arguments = call.arguments as? [String: Any],
            let path = arguments["path"] as? String else {
        return result(FlutterMethodNotImplemented)
      }
      do {
        let values = try URL(fileURLWithPath: path).resourceValues(
          forKeys: [.volumeAvailableCapacityForImportantUsageKey]
        )
        guard let bytes = values.volumeAvailableCapacityForImportantUsage else {
          return result(FlutterError(code: "STORAGE_UNAVAILABLE", message: nil, details: nil))
        }
        result(bytes)
      } catch {
        result(FlutterError(code: "STORAGE_UNAVAILABLE", message: nil, details: nil))
      }
    }

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(screenCaptureChanged),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )
  }

  override func applicationWillResignActive(_ application: UIApplication) {
    if secureModeEnabled { addPrivacyShield() }
    super.applicationWillResignActive(application)
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    updatePrivacyShield()
  }

  @objc private func screenCaptureChanged() {
    updatePrivacyShield()
  }

  private func updatePrivacyShield() {
    if secureModeEnabled && UIScreen.main.isCaptured {
      addPrivacyShield()
    } else {
      removePrivacyShield()
    }
  }

  private func addPrivacyShield() {
    guard let rootView = window?.rootViewController?.view,
          rootView.viewWithTag(privacyShieldTag) == nil else { return }
    let shield = UIView(frame: rootView.bounds)
    shield.tag = privacyShieldTag
    shield.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    shield.backgroundColor = .black
    rootView.addSubview(shield)
  }

  private func removePrivacyShield() {
    window?.rootViewController?.view.viewWithTag(privacyShieldTag)?.removeFromSuperview()
  }
}
