import Foundation
import MapKit
import Combine
import SwiftUI

// MARK: - Native Location Autocomplete (MapKit)

final class LocationSearchManager: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var query: String = "" {
        didSet {
            if query.trimmingCharacters(in: .whitespaces).count >= 2 {
                completer.queryFragment = query
            } else {
                suggestions = []
            }
        }
    }
    @Published var suggestions: [MKLocalSearchCompletion] = []
    
    let completer = MKLocalSearchCompleter()
    
    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = .address
    }
    
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        DispatchQueue.main.async {
            self.suggestions = Array(completer.results.prefix(6))
        }
    }
    
    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.suggestions = []
        }
    }
    
    func resolve(completion: MKLocalSearchCompletion, handler: @escaping (String, Double, Double, String) -> Void) {
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        search.start { response, _ in
            guard let item = response?.mapItems.first else { return }
            let coord = item.location.coordinate
            let tzId = item.timeZone?.identifier ?? TimeZone.current.identifier
            let fullName = [completion.title, completion.subtitle]
                .filter { !$0.isEmpty }
                .joined(separator: ", ")
            DispatchQueue.main.async {
                handler(fullName, coord.latitude, coord.longitude, tzId)
            }
        }
    }
}
