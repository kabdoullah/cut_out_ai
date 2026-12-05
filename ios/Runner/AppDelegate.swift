import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Long press on a cutout: copy the image to the pasteboard.
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CutoutClipboard")
    else { return }
    FlutterMethodChannel(name: "cutout_ai/clipboard", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { call, result in
        guard call.method == "copyImage",
          let args = call.arguments as? [String: Any],
          let path = args["path"] as? String
        else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let data = FileManager.default.contents(atPath: path) else {
          result(FlutterError(code: "copy_failed", message: "Fichier introuvable", details: nil))
          return
        }
        // PNG data keeps the transparency when pasted.
        UIPasteboard.general.setData(data, forPasteboardType: "public.png")
        // iOS shows no system confirmation: the app shows its own.
        result(false)
      }
  }
}
