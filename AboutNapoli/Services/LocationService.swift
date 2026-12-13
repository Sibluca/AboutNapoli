import Foundation
import CoreLocation
import Observation

/// The user's position, used only to tell when you are really at a place.
/// Works with the "While Using the App" permission and asks nothing until the user turns it on.
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var lastLocation: CLLocation?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter = 25
        authorization = manager.authorizationStatus
    }

    var isAuthorized: Bool {
        authorization == .authorizedWhenInUse || authorization == .authorizedAlways
    }

    /// Denied in Settings, or not allowed on this device.
    var isDenied: Bool {
        authorization == .denied || authorization == .restricted
    }

    /// Shows the system prompt (only the first time).
    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    /// Starts the updates if the user has already given permission.
    func start() {
        guard isAuthorized else { return }
        manager.startUpdatingLocation()
    }

    /// Stops the updates (the app went to the background).
    func stop() {
        manager.stopUpdatingLocation()
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if isAuthorized {
            manager.startUpdatingLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last,
              location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= 100 else { return }
        lastLocation = location
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // No position for now: it tries again by itself.
    }
}
