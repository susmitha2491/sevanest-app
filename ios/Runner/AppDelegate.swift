import Flutter
import UIKit
import UserNotifications
import CoreLocation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, CLLocationManagerDelegate {
  private let locationChannelName = "com.sevanest.worker/location"
  private var locationManager: CLLocationManager?
  private var pendingLocationResult: FlutterResult?
  private var pendingPermissionResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }

    if let controller = window?.rootViewController as? FlutterViewController {
      let locationChannel = FlutterMethodChannel(name: locationChannelName, binaryMessenger: controller.binaryMessenger)

      locationChannel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
        guard let self = self else { return }

        switch call.method {
        case "isLocationServiceEnabled":
          let enabled = CLLocationManager.locationServicesEnabled()
          result(enabled)

        case "checkPermission":
          let status: CLAuthorizationStatus
          if #available(iOS 14.0, *) {
            status = self.getOrCreateLocationManager().authorizationStatus
          } else {
            status = CLLocationManager.authorizationStatus()
          }
          let granted = (status == .authorizedWhenInUse || status == .authorizedAlways)
          result(granted)

        case "requestPermission":
          let status: CLAuthorizationStatus
          if #available(iOS 14.0, *) {
            status = self.getOrCreateLocationManager().authorizationStatus
          } else {
            status = CLLocationManager.authorizationStatus()
          }
          if status == .authorizedWhenInUse || status == .authorizedAlways {
            result(true)
          } else if status == .denied || status == .restricted {
            result(false)
          } else {
            self.pendingPermissionResult = result
            self.getOrCreateLocationManager().requestWhenInUseAuthorization()
          }

        case "getCurrentPosition":
          guard CLLocationManager.locationServicesEnabled() else {
            result(FlutterError(code: "SERVICE_DISABLED", message: "Location services are disabled on your device. Please enable GPS.", details: nil))
            return
          }
          let status: CLAuthorizationStatus
          if #available(iOS 14.0, *) {
            status = self.getOrCreateLocationManager().authorizationStatus
          } else {
            status = CLLocationManager.authorizationStatus()
          }
          guard status == .authorizedWhenInUse || status == .authorizedAlways else {
            result(FlutterError(code: "PERMISSION_DENIED", message: "Location permission was denied. Please allow location access in your device settings.", details: nil))
            return
          }

          let manager = self.getOrCreateLocationManager()
          if let location = manager.location {
            if abs(location.timestamp.timeIntervalSinceNow) < 60 {
              result([
                "latitude": location.coordinate.latitude,
                "longitude": location.coordinate.longitude
              ])
              return
            }
          }

          self.pendingLocationResult = result
          manager.requestLocation()

        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func getOrCreateLocationManager() -> CLLocationManager {
    if let existing = locationManager {
      return existing
    }
    let manager = CLLocationManager()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    locationManager = manager
    return manager
  }

  // MARK: - CLLocationManagerDelegate

  func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
    if let pending = pendingPermissionResult {
      let granted = (status == .authorizedWhenInUse || status == .authorizedAlways)
      pending(granted)
      pendingPermissionResult = nil
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if #available(iOS 14.0, *) {
      if let pending = pendingPermissionResult {
        let status = manager.authorizationStatus
        let granted = (status == .authorizedWhenInUse || status == .authorizedAlways)
        pending(granted)
        pendingPermissionResult = nil
      }
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    if let location = locations.last, let pending = pendingLocationResult {
      pending([
        "latitude": location.coordinate.latitude,
        "longitude": location.coordinate.longitude
      ])
      pendingLocationResult = nil
    }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    if let pending = pendingLocationResult {
      pending(FlutterError(code: "UNAVAILABLE", message: error.localizedDescription, details: nil))
      pendingLocationResult = nil
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

