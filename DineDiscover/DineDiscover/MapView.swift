//
//  MapView.swift
//  DineDiscover
//
//  Created by STUDENT on 2025-11-15.
//

import SwiftUI
import MapKit
import UIKit

struct MapView: View {
    @EnvironmentObject var locationManager: LocationManager
    @EnvironmentObject var restaurantManager: RestaurantManager
    
    // MARK: - State Properties
    @State private var isLoadingRestaurants = false
    @State private var selectedPlaceAnnotation: (name: String, coordinate: CLLocationCoordinate2D)? = nil
    @State private var isCardVisible = false
    @State private var showLocationPermissionAlert = false
    @State private var searchText = ""
    @State private var searchResults: [String] = []
    @State private var isSearching = false
    @State private var searchDebounceTimer: Timer?
    @State private var searchSuggestions: [String] = []
    @State private var searchHistory: [String] = []
    @State private var isShowingSuggestions = false
    @State private var lastSearchQuery = ""
    @State private var route: MKRoute?
    @State private var isShowingRoute = false
    @State private var currentRouteRestaurant: Restaurant?
    
    // MARK: - Constants
    private let cardHeight: CGFloat = 450
    
    // Camera position state
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 6.914682, longitude: 79.973329),
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    ))
    
    // MARK: - Loading indicators are inlined in Map content to satisfy MapContent constraints
    private var mapLayer: some View {
        Map(position: $cameraPosition) {
            // Show loading indicator near current location (avoid ForEach in MapContent)
            if isLoadingRestaurants, let loc = locationManager.location?.coordinate {
                Annotation("Loading...", coordinate: loc) {
                    ProgressView()
                        .scaleEffect(1.2)
                        .padding(6)
                        .background(Circle().fill(Color(.systemBackground)))
                        .shadow(radius: 2)
                }
            }
            
            // Show user location
            UserAnnotation()
            
            // Show selected place annotation
            if let place = selectedPlaceAnnotation {
                Annotation(place.name, coordinate: place.coordinate) {
                    SelectedPlaceAnnotationView(name: place.name)
                }
            }
            
            // Show route if available
            if let currentRoute = route, isShowingRoute {
                MapPolyline(currentRoute)
                    .stroke(.blue, lineWidth: 5)
                    .mapOverlayLevel(level: .aboveRoads)
            }
            
            // Show restaurant annotations
            ForEach(restaurantManager.filteredRestaurants, id: \.id) { restaurant in
                Annotation(restaurant.name, coordinate: restaurant.coordinate) {
                    RestaurantAnnotationView(
                        restaurant: restaurant,
                        isSelected: restaurantManager.selectedRestaurant?.id == restaurant.id,
                        onMapTap: { toggleRoute(to: restaurant) }
                    )
                    .onTapGesture {
                        restaurantManager.selectedRestaurant = restaurant
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            isCardVisible = true
                        }
                    }
                }
            }
        }
        .mapStyle(.standard)
        .mapControls {
            MapUserLocationButton()
        }
        .ignoresSafeArea()
        .onAppear {
            setupMap()
        }
        .onChange(of: locationManager.location) { oldValue, newValue in
            handleLocationUpdate(oldValue: oldValue, newValue: newValue)
        }
        .onChange(of: locationManager.authorizationStatus) { oldStatus, newStatus in
            handleAuthorizationStatusChange(oldStatus: oldStatus, newStatus: newStatus)
        }
        .onChange(of: restaurantManager.selectedRestaurant) { _, newRestaurant in
            guard let restaurant = newRestaurant else { return }
            // Open the card and move camera to the restaurant when selected externally
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                isCardVisible = true
            }
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: restaurant.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                )
            )
        }
    }
    
    // MARK: - Main Map View
    var body: some View {
        ZStack {
            // Map View
            mapLayer
            
            VStack {
                // Search bar
                HStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        
                        TextField("Search restaurants, locations...", text: $searchText)
                            .textFieldStyle(PlainTextFieldStyle())
                            .onChange(of: searchText) { _, newValue in
                                // Debounced search - wait 300ms after user stops typing
                                searchDebounceTimer?.invalidate()
                                
                                if newValue.isEmpty {
                                    searchResults = []
                                    searchSuggestions = []
                                    isShowingSuggestions = false
                                } else {
                                    searchDebounceTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { _ in
                                        performAdvancedSearch()
                                    }
                                }
                            }
                            .onSubmit {
                                // Immediate search on submit
                                searchDebounceTimer?.invalidate()
                                performAdvancedSearch()
                                addToSearchHistory(searchText)
                                isShowingSuggestions = false
                            }
                        
                        if !searchText.isEmpty {
                            Button(action: {
                                searchText = ""
                                searchResults = []
                                searchSuggestions = []
                                isShowingSuggestions = false
                                selectedPlaceAnnotation = nil
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.systemBackground))
                    .cornerRadius(10)
                    .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                    
                    if isSearching {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 50)
                
                // Cuisine Filter Tabs
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(CuisineType.allCases, id: \.self) { cuisine in
                            CuisineFilterTab(
                                title: cuisine.rawValue,
                                isSelected: restaurantManager.selectedCuisineFilter == cuisine,
                                action: {
                                    restaurantManager.setCuisineFilter(cuisine)
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 8)
                
                Spacer()
            }
            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: {
                        // Use iOS 17 MapKit userLocation camera
                        let fallbackCenter = locationManager.location?.coordinate ?? CLLocationCoordinate2D(latitude: 6.914682, longitude: 79.973329)
                        withAnimation {
                            cameraPosition = .userLocation(
                                fallback: .region(
                                    MKCoordinateRegion(
                                        center: fallbackCenter,
                                        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                                    )
                                )
                            )
                        }
                        // Optionally trigger a load near current location
                        if let coord = locationManager.location?.coordinate, restaurantManager.restaurants.isEmpty {
                            restaurantManager.loadRestaurants(near: coord)
                        } else if locationManager.location == nil {
                            locationManager.getCurrentLocation()
                        }
                    }) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.blue)
                            .padding(12)
                            .background(Color(.systemBackground))
                            .clipShape(Circle())
                            .shadow(radius: 4)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 16)
                    .padding(.bottom, 24)
                }
            }
            
            // Search results overlay
            if (!searchResults.isEmpty && !searchText.isEmpty) || isShowingSuggestions {
                VStack {
                    Spacer()
                    LazyVStack(spacing: 0) {
                        // Search suggestions section
                        if isShowingSuggestions && !searchSuggestions.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    Text("Suggestions")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                        .padding(.horizontal, 16)
                                        .padding(.top, 12)
                                    Spacer()
                                }
                                
                                ForEach(searchSuggestions, id: \.self) { suggestion in
                                    Button(action: {
                                        searchText = suggestion.hasPrefix("🍽️ ") ? 
                                            String(suggestion.dropFirst(3)) : suggestion
                                        isShowingSuggestions = false
                                        searchDebounceTimer?.invalidate()
                                        performAdvancedSearch()
                                    }) {
                                        HStack {
                                            if suggestion.hasPrefix("🍽️ ") {
                                                Text("🍽️")
                                                    .font(.system(size: 16))
                                            }
                                            
                                            Text(suggestion.hasPrefix("🍽️ ") ? 
                                                String(suggestion.dropFirst(3)) : suggestion)
                                                .font(.system(size: 16))
                                                .foregroundColor(.primary)
                                            
                                            Spacer()
                                            
                                            Image(systemName: "arrow.up.left")
                                                .font(.caption)
                                                .foregroundColor(.gray)
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 12)
                                        .background(Color(.systemBackground))
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    
                                    if suggestion != searchSuggestions.last {
                                        Divider()
                                            .padding(.leading, 16)
                                    }
                                }
                            }
                            .background(Color(.systemBackground))
                            .cornerRadius(12)
                            .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                            .padding(.horizontal)
                            .padding(.bottom, 8)
                        }
                        
                        // Search results section
                        if !searchResults.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    Text("Results")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                        .padding(.horizontal, 16)
                                        .padding(.top, 12)
                                    Spacer()
                                }
                                
                                ForEach(searchResults, id: \.self) { result in
                                    SearchResultRow(result: result) {
                                        searchForLocation(result)
                                        isShowingSuggestions = false
                                    }
                                }
                            }
                            .background(Color(.systemBackground))
                            .cornerRadius(16, corners: [.topLeft, .topRight])
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: -5)
                            .frame(maxHeight: 300)
                        }
                    }
                }
                .edgesIgnoringSafeArea(.bottom)
            }
            
            // Location permission overlay
            if locationManager.authorizationStatus == .notDetermined {
                LocationPermissionView()
            }
            
            // Loading indicator (only if we still don't have a location and no data yet, and permission UI isn't showing)
            if locationManager.isLoading &&
               locationManager.location == nil &&
               restaurantManager.restaurants.isEmpty &&
               locationManager.authorizationStatus != .notDetermined {
                VStack {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                        .scaleEffect(1.5)
                    Text("Getting your location...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(radius: 8)
            }
            
            // Error message
            if let errorMessage = locationManager.errorMessage {
                VStack {
                    Image(systemName: "location.slash")
                        .font(.largeTitle)
                        .foregroundColor(.red)
                    Text(errorMessage)
                        .font(.body)
                        .multilineTextAlignment(.center)
                    Button("Try Again") {
                        locationManager.getCurrentLocation()
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 8)
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(radius: 8)
                .padding()
            }
        }
        .slidingDetailCard(
            isCardVisible: $isCardVisible,
            cardHeight: cardHeight
        ) {
            if let restaurant = restaurantManager.selectedRestaurant {
                RestaurantMapCard(
                    restaurant: restaurant,
                    onDismiss: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isCardVisible = false
                        }
                    },
                    onLocateMe: {
                        if let coord = locationManager.location?.coordinate {
                            withAnimation {
                                cameraPosition = .region(
                                    MKCoordinateRegion(
                                        center: coord,
                                        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                                    )
                                )
                            }
                        } else {
                            locationManager.getCurrentLocation()
                        }
                    }
                )
                .environmentObject(restaurantManager)
                .environmentObject(locationManager)
            }
        }
        .alert("Location Access Required", isPresented: $showLocationPermissionAlert) {
            Button("Settings") {
                if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(settingsUrl)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Please enable location access in Settings to find nearby restaurants.")
        }
    }
    
    // MARK: - Route Handling
    private func toggleRoute(to restaurant: Restaurant) {
        if isShowingRoute && currentRouteRestaurant?.id == restaurant.id {
            // Hide route if already showing for this restaurant
            withAnimation {
                isShowingRoute = false
                route = nil
                currentRouteRestaurant = nil
            }
        } else {
            // Show route to this restaurant
            showRoute(to: restaurant)
        }
    }
    
    // Show route to a specific restaurant
    private func showRoute(to restaurant: Restaurant) {
        guard let userLocation = locationManager.location?.coordinate else {
            print("User location not available")
            return
        }
        
        let sourcePlacemark = MKPlacemark(coordinate: userLocation)
        let destinationPlacemark = MKPlacemark(coordinate: restaurant.coordinate)
        
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: sourcePlacemark)
        request.destination = MKMapItem(placemark: destinationPlacemark)
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        directions.calculate { response, error in
            if let error = error {
                print("Error calculating route: \(error.localizedDescription)")
                self.openGoogleMapsDirectly(to: restaurant)
                return
            }
            
            guard let route = response?.routes.first else {
                print("No route found")
                self.openGoogleMapsDirectly(to: restaurant)
                return
            }
            
            DispatchQueue.main.async {
                withAnimation {
                    self.route = route
                    self.isShowingRoute = true
                    self.currentRouteRestaurant = restaurant
                    
                    // Update map region to show the entire route
                    let region = MKCoordinateRegion(route.polyline.boundingMapRect)
                    self.cameraPosition = .region(region)
                }
            }
        }
    }
    
    // Fallback to Google Maps if route calculation fails
    private func openGoogleMapsDirectly(to restaurant: Restaurant) {
        let dest = "\(restaurant.coordinate.latitude),\(restaurant.coordinate.longitude)"
        let originCoord: String? = {
            if let loc = locationManager.location?.coordinate {
                return "\(loc.latitude),\(loc.longitude)"
            }
            return nil
        }()
        
        // Try Google Maps app first
        let saddrParam = originCoord ?? ""
        if let appUrl = URL(string: "comgooglemaps://?saddr=\(saddrParam)&daddr=\(dest)&directionsmode=driving"),
           UIApplication.shared.canOpenURL(appUrl) {
            UIApplication.shared.open(appUrl)
            return
        }
        
        // Web fallback
        let originWeb = originCoord ?? "Current+Location"
        if let web = URL(string: "https://www.google.com/maps/dir/?api=1&origin=\(originWeb)&destination=\(dest)&travelmode=driving") {
            UIApplication.shared.open(web)
        }
    }
}

// MARK: - Helper Methods
private extension MapView {
    func setupMap() {
        print("🌍 MapView appeared")
        if locationManager.location == nil {
            locationManager.getCurrentLocation()
        }
        
        // Fallback for delayed location updates
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            if self.restaurantManager.restaurants.isEmpty,
               let location = self.locationManager.location?.coordinate {
                print("⏱️ Loading restaurants after delay")
                self.restaurantManager.loadRestaurants(near: location)
            } else if self.restaurantManager.restaurants.isEmpty && self.locationManager.location == nil {
                let fallback = CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612)
                print("⏱️ No location yet. Using fallback coordinate: \(fallback)")
                withAnimation {
                    self.cameraPosition = .region(
                        MKCoordinateRegion(
                            center: fallback,
                            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                        )
                    )
                }
                self.restaurantManager.loadRestaurants(near: fallback)
                self.locationManager.isLoading = false
            }
        }
    }
    
    func handleLocationUpdate(oldValue: CLLocation?, newValue: CLLocation?) {
        guard let location = newValue else { return }
        print("📍 Location updated: \(location.coordinate.latitude), \(location.coordinate.longitude)")
        
        withAnimation(.easeInOut(duration: 0.5)) {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: location.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                )
            )
        }
        
        if !isLoadingRestaurants {
            isLoadingRestaurants = true
            restaurantManager.loadRestaurants(near: location.coordinate)
            isLoadingRestaurants = false
        }
        locationManager.isLoading = false
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.isLoadingRestaurants = false
        }
    }
    
    func handleAuthorizationStatusChange(oldStatus: CLAuthorizationStatus, newStatus: CLAuthorizationStatus) {
        if newStatus == .denied || newStatus == .restricted {
            showLocationPermissionAlert = true
        }
    }
    
    private func addToSearchHistory(_ query: String) {
        guard !query.isEmpty && query.count > 1 else { return }
        
        // Remove if already exists
        searchHistory.removeAll { $0.lowercased() == query.lowercased() }
        
        // Add to beginning
        searchHistory.insert(query, at: 0)
        
        // Keep only last 10 searches
        if searchHistory.count > 10 {
            searchHistory = Array(searchHistory.prefix(10))
        }
    }
}

// MARK: - Search Functionality
extension MapView {
    private func performAdvancedSearch() {
        guard !searchText.isEmpty else { 
            searchResults = []
            searchSuggestions = []
            return 
        }
        
        isSearching = true
        lastSearchQuery = searchText
        
        let searchTerms = searchText.lowercased().components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        print("🔍 Advanced searching for: '\(searchText)' with terms: \(searchTerms)")
        
        // Generate search suggestions based on partial matches
        generateSearchSuggestions(searchTerms: searchTerms)
        
        // Enhanced location and cafe search with fuzzy matching
        let locationMatches = performFuzzySearch(
            items: getAllLocationsAndCafes(),
            searchTerms: searchTerms,
            isRestaurant: false
        )
        
        // Enhanced restaurant search with fuzzy matching
        let restaurantMatches = performFuzzySearch(
            items: restaurantManager.filteredRestaurants.map { $0.name },
            searchTerms: searchTerms,
            isRestaurant: true
        )
        
        // Combine and sort results with advanced ranking
        let allResults = combineAndRankResults(
            locationMatches: locationMatches,
            restaurantMatches: restaurantMatches,
            searchTerms: searchTerms
        )
        
        searchResults = allResults
        print("📋 Advanced search results: \(searchResults)")
        isSearching = false
    }
    
    private func performFuzzySearch(items: [String], searchTerms: [String], isRestaurant: Bool) -> [(item: String, score: Double)] {
        var matches: [(item: String, score: Double)] = []
        
        for item in items {
            let itemLower = item.lowercased()
            var totalScore: Double = 0
            
            for term in searchTerms {
                let termScore = calculateFuzzyScore(item: itemLower, term: term)
                totalScore += termScore
            }
            
            // Average score across all terms
            let averageScore = totalScore / Double(searchTerms.count)
            
            // Only include items with a minimum score threshold
            if averageScore > 0.2 {
                let displayItem = isRestaurant ? "🍽️ \(item)" : item
                matches.append((item: displayItem, score: averageScore))
                
                if isRestaurant {
                    print("✅ Restaurant fuzzy match: '\(item)' (score: \(averageScore))")
                } else {
                    print("✅ Location fuzzy match: '\(item)' (score: \(averageScore))")
                }
            }
        }
        
        return matches.sorted { $0.score > $1.score }
    }
    
    private func calculateFuzzyScore(item: String, term: String) -> Double {
        let itemLower = item.lowercased()
        let termLower = term.lowercased()
        
        // Exact match
        if itemLower == termLower {
            return 1.0
        }
        
        // Prefix match
        if itemLower.hasPrefix(termLower) {
            return 0.9
        }
        
        // Suffix match
        if itemLower.hasSuffix(termLower) {
            return 0.8
        }
        
        // Contains match
        if itemLower.contains(termLower) {
            return 0.7
        }
        
        // Levenshtein distance for fuzzy matching
        let distance = levenshteinDistance(itemLower, termLower)
        let maxLength = max(itemLower.count, termLower.count)
        let similarity = 1.0 - (Double(distance) / Double(maxLength))
        
        // Only return meaningful similarity scores
        return similarity > 0.3 ? similarity * 0.6 : 0.0
    }
    
    private func levenshteinDistance(_ str1: String, _ str2: String) -> Int {
        let str1Array = Array(str1)
        let str2Array = Array(str2)
        let str1Count = str1Array.count
        let str2Count = str2Array.count
        
        var matrix = Array(repeating: Array(repeating: 0, count: str2Count + 1), count: str1Count + 1)
        
        for i in 0...str1Count {
            matrix[i][0] = i
        }
        
        for j in 0...str2Count {
            matrix[0][j] = j
        }
        
        for i in 1...str1Count {
            for j in 1...str2Count {
                let cost = str1Array[i-1] == str2Array[j-1] ? 0 : 1
                matrix[i][j] = min(
                    matrix[i-1][j] + 1,      // deletion
                    matrix[i][j-1] + 1,      // insertion
                    matrix[i-1][j-1] + cost  // substitution
                )
            }
        }
        
        return matrix[str1Count][str2Count]
    }
    
    private func generateSearchSuggestions(searchTerms: [String]) {
        var suggestions: Set<String> = []
        
        // Get partial matches from locations
        for location in getAllLocationsAndCafes() {
            let locationLower = location.lowercased()
            for term in searchTerms {
                if locationLower.hasPrefix(term) && locationLower != term {
                    suggestions.insert(location)
                }
            }
        }
        
        // Get partial matches from restaurants
        for restaurant in restaurantManager.filteredRestaurants {
            let restaurantLower = restaurant.name.lowercased()
            for term in searchTerms {
                if restaurantLower.hasPrefix(term) && restaurantLower != term {
                    suggestions.insert("🍽️ \(restaurant.name)")
                }
            }
        }
        
        // Add search history matches
        for historyItem in searchHistory {
            let historyLower = historyItem.lowercased()
            for term in searchTerms {
                if historyLower.hasPrefix(term) && historyLower != term {
                    suggestions.insert(historyItem)
                }
            }
        }
        
        searchSuggestions = Array(suggestions).sorted().prefix(5).map { String($0) }
        isShowingSuggestions = !searchSuggestions.isEmpty
    }
    
    private func combineAndRankResults(locationMatches: [(item: String, score: Double)], restaurantMatches: [(item: String, score: Double)], searchTerms: [String]) -> [String] {
        var allMatches = locationMatches + restaurantMatches
        
        // Sort by score (highest first), then by type (locations before restaurants), then alphabetically
        allMatches.sort { first, second in
            if abs(first.score - second.score) > 0.01 {
                return first.score > second.score
            }
            
            // Prefer locations over restaurants for similar scores
            if !first.item.hasPrefix("🍽️") && second.item.hasPrefix("🍽️") {
                return true
            } else if first.item.hasPrefix("🍽️") && !second.item.hasPrefix("🍽️") {
                return false
            }
            
            // Alphabetical order as final tie-breaker
            return first.item < second.item
        }
        
        return allMatches.map { $0.item }
    }
    
    private func getAllLocationsAndCafes() -> [String] {
        return [
            // Cities
            "Colombo, Sri Lanka",
            "Kandy, Sri Lanka", 
            "Galle, Sri Lanka",
            "Jaffna, Sri Lanka",
            "Negombo, Sri Lanka",
            "Malabe, Sri Lanka",
            
            // Specific Cafes in Colombo
            "The Commons Colombo",
            "Barefoot Garden Cafe",
            "Coffee Bean Colombo",
            "Tropical Garden",
            "Krrish Cafe",
            
            // Specific Cafes in Kandy
            "The Empire Cafe",
            "Helga's Folly Hilltop",
            "Kandy City Cafe",
            
            // Specific Cafes in Galle
            "Fort Galle Cafe",
            "Pedlar Street Cafe",
            "Galle Fort Cafe",
            
            // Specific Cafes in Jaffna
            "Jaffna Heritage Cafe",
            "Jaffna City Cafe",
            
            // Specific Cafes in Negombo
            "Beach Wadiya Cafe",
            "Negombo Lagoon Cafe",
            
            // Additional Locations
            "Land of Kings",
            "Royal Garden",
            "Paradise Island"
        ]
    }
    
    private func searchForLocation(_ locationName: String) {
        print("📍 Navigating to: '\(locationName)'")
        
        // Check if this is a restaurant selection (has 🍽️ prefix)
        if locationName.hasPrefix("🍽️ ") {
            let restaurantName = String(locationName.dropFirst(3)) // Remove "🍽️ " prefix
            
            // Find the restaurant in filtered restaurants
            if let restaurant = restaurantManager.filteredRestaurants.first(where: { $0.name == restaurantName }) {
                print("🍽️ Moving to restaurant: '\(restaurant.name)' at \(restaurant.coordinate)")
                
                // Move camera to restaurant location
                cameraPosition = .region(
                    MKCoordinateRegion(
                        center: restaurant.coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                    )
                )
                
                // Show the restaurant details
                restaurantManager.selectedRestaurant = restaurant
                isCardVisible = true
                selectedPlaceAnnotation = nil
                
                // Clear search text
                searchText = ""
                searchResults = []
            } else {
                print("❌ Restaurant not found: '\(restaurantName)'")
            }
            return
        }
        
        let locationsAndCafes: [String: CLLocationCoordinate2D] = [
            // Cities
            "Colombo, Sri Lanka": CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612),
            "Kandy, Sri Lanka": CLLocationCoordinate2D(latitude: 7.2906, longitude: 80.6337),
            "Galle, Sri Lanka": CLLocationCoordinate2D(latitude: 6.0535, longitude: 80.2200),
            "Jaffna, Sri Lanka": CLLocationCoordinate2D(latitude: 9.6615, longitude: 80.0073),
            "Negombo, Sri Lanka": CLLocationCoordinate2D(latitude: 7.2087, longitude: 79.8358),
            "Malabe, Sri Lanka": CLLocationCoordinate2D(latitude: 6.9059, longitude: 79.9574),
            
            // Specific Cafes in Colombo
            "The Commons Colombo": CLLocationCoordinate2D(latitude: 6.9314, longitude: 79.8577),
            "Barefoot Garden Cafe": CLLocationCoordinate2D(latitude: 6.9191, longitude: 79.8481),
            "Coffee Bean Colombo": CLLocationCoordinate2D(latitude: 6.9347, longitude: 79.8520),
            "Tropical Garden": CLLocationCoordinate2D(latitude: 6.9279, longitude: 79.8563),
            "Krrish Cafe": CLLocationCoordinate2D(latitude: 6.9189, longitude: 79.8612),
            
            // Specific Cafes in Kandy
            "The Empire Cafe": CLLocationCoordinate2D(latitude: 7.2934, longitude: 80.6398),
            "Helga's Folly Hilltop": CLLocationCoordinate2D(latitude: 7.2876, longitude: 80.6342),
            "Kandy City Cafe": CLLocationCoordinate2D(latitude: 7.2956, longitude: 80.6389),
            
            // Specific Cafes in Galle
            "Fort Galle Cafe": CLLocationCoordinate2D(latitude: 6.0568, longitude: 80.2155),
            "Pillar Galle": CLLocationCoordinate2D(latitude: 6.0535, longitude: 80.2200),
            "The Tuna & The Crab": CLLocationCoordinate2D(latitude: 6.0589, longitude: 80.2167),
            
            // Specific Cafes in Negombo
            "Beach Wadiya Cafe": CLLocationCoordinate2D(latitude: 7.2102, longitude: 79.8345),
            "Lords Restaurant": CLLocationCoordinate2D(latitude: 7.2078, longitude: 79.8367),
            "Golden Star Cafe": CLLocationCoordinate2D(latitude: 7.2095, longitude: 79.8321),
            
            // Additional Locations (including "Land of Kings")
            "Land of Kings": CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612),
            "Royal Garden": CLLocationCoordinate2D(latitude: 7.2906, longitude: 80.6337),
            "Paradise Island": CLLocationCoordinate2D(latitude: 6.0535, longitude: 80.2200)
        ]
        
        if let location = locationsAndCafes[locationName] {
            print("🗺️ Moving to coordinates: \(location)")
            
            // Move camera to searched location
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: location,
                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                )
            )
            
            // Load restaurants near searched location
            restaurantManager.loadRestaurants(near: location)
            selectedPlaceAnnotation = (name: locationName, coordinate: location)
            
            // Clear search text
            searchText = ""
            searchResults = []
        } else {
            print("❌ Location not found: '\(locationName)'")
        }
    }
}

struct RestaurantAnnotationView: View {
    let restaurant: Restaurant
    var isSelected: Bool = false
    var onMapTap: (() -> Void)? = nil
    
    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                Circle()
                    .fill(isSelected ? Color.blue : Color.red)
                    .frame(width: isSelected ? 34 : 30, height: isSelected ? 34 : 30)
                    .overlay(
                        Group {
                            if isSelected {
                                Circle()
                                    .stroke(Color.white, lineWidth: 3)
                                    .shadow(radius: 3)
                            }
                        }
                    )
                
                Image(systemName: "fork.knife")
                    .foregroundColor(.white)
                    .font(.system(size: 12, weight: .bold))
            }
            
            HStack(spacing: 2) {
                Image(systemName: "star.fill")
                    .font(.system(size: 8))
                    .foregroundColor(.yellow)
                Text(String(format: "%.1f", restaurant.rating))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color(.systemBackground))
            .cornerRadius(8)
            .shadow(radius: 2)

            if let onMapTap = onMapTap {
                Button(action: onMapTap) {
                    Image(systemName: "map")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.blue)
                        .padding(4)
                        .background(Color(.systemBackground))
                        .clipShape(Capsule())
                        .shadow(radius: 1)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Supporting Views

struct SelectedPlaceAnnotationView: View {
    let name: String
    
    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: "star.circle.fill")
                .foregroundColor(.yellow)
                .font(.system(size: 28))
                .shadow(radius: 3)
            Text(name)
                .font(.caption)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color(.systemBackground))
                .cornerRadius(8)
                .shadow(radius: 2)
        }
    }
}

// MARK: - Cuisine Filter Tab
struct CuisineFilterTab: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .cornerRadius(16)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Cuisine Type Filter
struct CuisineTypeFilter: View {
    let cuisineType: CuisineType
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                Image(systemName: cuisineType.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(isSelected ? .white : cuisineType.color.opacity(0.8))
                
                Text(cuisineType.rawValue)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(1)
            }
            .frame(width: 60, height: 44)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? cuisineType.color : Color(.systemGray6))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Search Results View
struct SearchResultRow: View {
    let result: String
    let onTap: () -> Void
    
    private var isCafe: Bool {
        result.lowercased().contains("cafe") || 
        result.lowercased().contains("coffee") ||
        result.lowercased().contains("bean") ||
        result.lowercased().contains("garden") ||
        result.lowercased().contains("commons") ||
        result.lowercased().contains("wadiya") ||
        result.lowercased().contains("empire") ||
        result.lowercased().contains("folly") ||
        result.lowercased().contains("pillar") ||
        result.lowercased().contains("tuna") ||
        result.lowercased().contains("crab") ||
        result.lowercased().contains("lords") ||
        result.lowercased().contains("golden")
    }
    
    private var isCity: Bool {
        result.lowercased().contains("sri lanka")
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(result)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        if isCafe {
                            Image(systemName: "cup.and.saucer.fill")
                                .foregroundColor(.orange)
                                .font(.caption)
                        } else if isCity {
                            Image(systemName: "building.2.fill")
                                .foregroundColor(.blue)
                                .font(.caption)
                        }
                    }
                    
                    if isCafe {
                        Text("Cafe")
                            .font(.caption)
                            .foregroundColor(.orange)
                    } else if isCity {
                        Text("City")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.gray)
                    .font(.caption)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(PlainButtonStyle())
        .background(Color(.systemBackground))
        .contentShape(Rectangle())
    }
}

// MARK: - Location Permission View
struct LocationPermissionView: View {
    @EnvironmentObject var locationManager: LocationManager
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "location.circle")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            VStack(spacing: 12) {
                Text("Find Restaurants Near You")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Allow DineDiscover to access your location to show nearby restaurants and personalized recommendations.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
            }
            
            Button(action: {
                locationManager.requestLocationPermission()
            }) {
                Text("Enable Location")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
            }
            .padding(.horizontal)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(radius: 10)
        .padding()
    }
}

#Preview {
    MapView()
        .environmentObject(LocationManager())
        .environmentObject(RestaurantManager())
}
