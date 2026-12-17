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
    // The system picker reports both cancellation and a missing camera as
    // an empty result. Check the requested rear camera before showing it.
    let camera = FlutterMethodChannel(
      name: "dev.arcane.ui/camera",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    camera.setMethodCallHandler { call, result in
      guard call.method == "available" else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(UIImagePickerController.isSourceTypeAvailable(.camera)
        && UIImagePickerController.isCameraDeviceAvailable(.rear))
    }
  }
}
