import Flutter
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var mediaStoreChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "GhostMediaStore") {
      let channel = FlutterMethodChannel(
        name: "com.mostakim.ghost/media_store",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { [weak self] call, result in
        if call.method == "saveToGallery" {
          guard
            let args = call.arguments as? [String: Any],
            let path = args["path"] as? String
          else {
            result(FlutterError(code: "INVALID_ARGS", message: "Missing path", details: nil))
            return
          }
          let isAudio = (args["isAudio"] as? Bool) ?? false
          self?.saveToPhotosGallery(path: path, isAudio: isAudio, result: result)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      self.mediaStoreChannel = channel
    }
  }

  private func saveToPhotosGallery(path: String, isAudio: Bool, result: @escaping FlutterResult) {
    if isAudio {
      // iOS Photos library only stores videos/images; audio is exposed in iOS Files -> On My iPhone/GHOST.
      result([
        "saved": false,
        "location": "Files (On My iPhone/GHOST)"
      ])
      return
    }

    let fileURL = URL(fileURLWithPath: path)
    guard FileManager.default.fileExists(atPath: path) else {
      result(FlutterError(code: "NOT_FOUND", message: "Media file not found", details: nil))
      return
    }

    let performSave = {
      PHPhotoLibrary.shared().performChanges({
        PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: fileURL)
      }) { success, error in
        DispatchQueue.main.async {
          if success {
            result([
              "saved": true,
              "location": "Photos Gallery"
            ])
          } else {
            result(
              FlutterError(
                code: "PHOTOS_ERROR",
                message: error?.localizedDescription ?? "Could not save video to Photos",
                details: nil
              )
            )
          }
        }
      }
    }

    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      if status == .authorized || status == .limited {
        performSave()
      } else {
        DispatchQueue.main.async {
          result([
            "saved": false,
            "location": "Files (On My iPhone/GHOST)"
          ])
        }
      }
    }
  }
}
