import Foundation
import MapKit

class SearchManager: NSObject, MKLocalSearchCompleterDelegate {
    @Published var searchResults: [MKLocalSearchCompletion] = []
    @Published var isSearching: Bool = false
    
    private let searchCompleter = MKLocalSearchCompleter()
    private var onResultsUpdate: (([MKLocalSearchCompletion]) -> Void)?
    
    override init() {
        super.init()
        searchCompleter.delegate = self
    }
    
    func performSearch(query: String, onResultsUpdate: @escaping ([MKLocalSearchCompletion]) -> Void) {
        guard !query.isEmpty else { 
            searchResults = []
            return 
        }
        
        self.onResultsUpdate = onResultsUpdate
        isSearching = true
        searchCompleter.queryFragment = query
        searchCompleter.resultTypes = [.pointOfInterest, .address]
        searchCompleter.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612),
            span: MKCoordinateSpan(latitudeDelta: 1.0, longitudeDelta: 1.0)
        )
    }
    
    func searchForLocation(_ searchCompletion: MKLocalSearchCompletion, completion: @escaping (CLLocationCoordinate2D?) -> Void) {
        let searchRequest = MKLocalSearch.Request(completion: searchCompletion)
        let search = MKLocalSearch(request: searchRequest)
        
        search.start { response, error in
            DispatchQueue.main.async {
                if let location = response?.mapItems.first?.placemark.coordinate {
                    completion(location)
                } else {
                    completion(nil)
                }
            }
        }
    }
    
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        searchResults = completer.results
        isSearching = false
        onResultsUpdate?(searchResults)
    }
    
    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        isSearching = false
        searchResults = []
        onResultsUpdate?([])
    }
}
