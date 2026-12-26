import CoreLocation
import Combine

final class CurrentPlace: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D?
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func request() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        if m.authorizationStatus != .notDetermined && m.authorizationStatus != .denied { m.requestLocation() }
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations list: [CLLocation]) { coordinate = list.last?.coordinate }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}
