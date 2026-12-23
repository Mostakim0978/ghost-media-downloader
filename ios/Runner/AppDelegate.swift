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
            result([
              "saved": false,
              "location": "Files",
              "error": "Missing media file path."
            ])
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
      result([
        "saved": false,
        "location": "Files (On My iPhone/GHOST)",
        "error": "iOS Photos only supports videos; audio saved in Files → GHOST."
      ])
      return
    }

    let fileURL = URL(fileURLWithPath: path)
    guard FileManager.default.fileExists(atPath: path) else {
      result([
        "saved": false,
        "location": "Files",
        "error": "Downloaded video file was not found on disk."
      ])
      return
    }

    let performSave = {
      PHPhotoLibrary.shared().performChanges({
        let request = PHAssetCreationRequest.forAsset()
        let options = PHAssetResourceCreationOptions()
        options.shouldMoveFile = false
        request.addResource(with: .video, fileURL: fileURL, options: options)
      }) { success, error in
        if success {
          DispatchQueue.main.async {
            result([
              "saved": true,
              "location": "Photos Gallery"
            ])
          }
        } else {
          // Fallback to PHAssetChangeRequest for certain MP4 containers
          PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: fileURL)
          }) { fallbackOk, fallbackErr in
            DispatchQueue.main.async {
              if fallbackOk {
                result([
                  "saved": true,
                  "location": "Photos Gallery"
                ])
              } else {
                let errMsg = fallbackErr?.localizedDescription
                  ?? error?.localizedDescription
                  ?? "iOS Photos could not import this video codec."
                result([
                  "saved": false,
                  "location": "Files (On My iPhone/GHOST)",
                  "error": errMsg
                ])
              }
            }
          }
        }
      }
    }

    let currentStatus = PHPhotoLibrary.authorizationStatus(for: .addOnly)
    if currentStatus == .authorized || currentStatus == .limited {
      performSave()
    } else if currentStatus == .notDetermined {
      PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
        if status == .authorized || status == .limited {
          performSave()
        } else {
          DispatchQueue.main.async {
            result([
              "saved": false,
              "location": "Files (On My iPhone/GHOST)",
              "error": "Photos permission denied. Enable Photos access for GHOST in iPhone Settings."
            ])
          }
        }
      }
    } else {
      result([
        "saved": false,
        "location": "Files (On My iPhone/GHOST)",
        "error": "Photos access is disabled. Enable it in iPhone Settings → GHOST → Photos."
      ])
    }
  }
}
