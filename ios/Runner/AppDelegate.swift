import UIKit
import Flutter
import CoreLocation

@main
@objc class AppDelegate: FlutterAppDelegate, CLLocationManagerDelegate {
  private let locationManager = CLLocationManager()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    // Routine: significant-location-change wakes the app (even after kill/reboot)
    // when the user moves ~500m, resolves the way-home trip, and pushes it to the
    // widget. Low-power, no continuous tracking, no background-mode entitlement.
    locationManager.delegate = self
    startRoutineMonitoringIfAuthorized()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func startRoutineMonitoringIfAuthorized() {
    if locationManager.authorizationStatus == .authorizedAlways {
      locationManager.startMonitoringSignificantLocationChanges()
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    startRoutineMonitoringIfAuthorized()
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let coord = locations.last?.coordinate else { return }
    applyRoutine(coord)
  }
}
