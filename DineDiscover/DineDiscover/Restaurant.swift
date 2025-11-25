//
//  Restaurant.swift
//  DineDiscover
//
//  Created by STUDENT on 2025-11-15.
//

import Foundation
import CoreLocation
import SwiftUI
import Combine

// MARK: - Cuisine Types
enum CuisineType: String, CaseIterable {
    case all = "All"
    case vegetarian = "Vegetarian"
    case meat = "Meat"
    case indian = "Indian"
    case italian = "Italian"
    case chinese = "Chinese"
    case japanese = "Japanese"
    case american = "American"
    case mediterranean = "Mediterranean"
    
    var icon: String {
        switch self {
        case .all:
            return "grid.3x3"
        case .vegetarian:
            return "leaf.fill"
        case .meat:
            return "fork.knife"
        case .indian:
            return "flame.fill"
        case .italian:
            return "wineglass.fill"
        case .chinese:
            return "takeoutbag.and.cup.and.straw.fill"
        case .japanese:
            return "fish.fill"
        case .american:
            return "flag.fill"
        case .mediterranean:
            return "sun.max.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .all:
            return .gray
        case .vegetarian:
            return .green
        case .meat:
            return .red
        case .indian:
            return .orange
        case .italian:
            return .purple
        case .chinese:
            return .purple
        case .japanese:
            return .pink
        case .american:
            return .blue
        case .mediterranean:
            return .yellow
        }
    }
    
    var keywords: [String] {
        switch self {
        case .all:
            return []
        case .vegetarian:
            return ["vegetarian", "vegan", "salad", "vegetable", "plant"]
        case .meat:
            return ["meat", "beef", "pork", "chicken", "steak", "burger"]
        case .indian:
            return ["indian", "curry", "masala", "tandoori", "biryani"]
        case .italian:
            return ["italian", "pasta", "pizza", "risotto", "lasagna"]
        case .chinese:
            return ["chinese", "dim sum", "noodles", "fried rice", "wok"]
        case .japanese:
            return ["japanese", "sushi", "ramen", "tempura", "teriyaki"]
        case .american:
            return ["american", "burger", "bbq", "grill", "diner"]
        case .mediterranean:
            return ["mediterranean", "greek", "turkish", "falafel", "hummus"]
        }
    }
}

import SwiftUI

struct Restaurant: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var cuisine: String
    var cuisineType: String
    var priceRange: String
    var rating: Double
    var distance: Double
    var isFavorite: Bool = false
    var tags: [String]
    let coordinate: CLLocationCoordinate2D
    let address: String
    let phoneNumber: String
    let imageURL: String?
    let description: String
    let isOpen: Bool
    
    init(name: String, cuisine: String, cuisineType: String, priceRange: String, rating: Double, distance: Double, tags: [String], coordinate: CLLocationCoordinate2D, address: String, phoneNumber: String, imageURL: String? = nil, description: String, isOpen: Bool = true) {
        self.name = name
        self.cuisine = cuisine
        self.cuisineType = cuisineType
        self.priceRange = priceRange
        self.rating = rating
        self.distance = distance
        self.tags = tags
        self.coordinate = coordinate
        self.address = address
        self.phoneNumber = phoneNumber
        self.imageURL = imageURL
        self.description = description
        self.isOpen = isOpen
    }
    
    static func == (lhs: Restaurant, rhs: Restaurant) -> Bool {
        return lhs.id == rhs.id
    }
}

class RestaurantManager: ObservableObject {
    @Published var restaurants: [Restaurant] = [] {
        didSet {
            filterRestaurants()
        }
    }
    @Published var selectedRestaurant: Restaurant?
    @Published var selectedCuisineFilter: CuisineType = .all {
        didSet {
            filterRestaurants()
        }
    }
    @Published var filteredRestaurants: [Restaurant] = []
    private var favoriteNames: Set<String> = []
    
    init() {
        // Update filtered restaurants whenever restaurants or filter changes
        $restaurants
            .combineLatest($selectedCuisineFilter)
            .map { restaurants, filter in
                self.filterRestaurants(restaurants: restaurants, by: filter)
            }
            .assign(to: &$filteredRestaurants)
    }
    
    private func filterRestaurants(restaurants: [Restaurant], by cuisine: CuisineType) -> [Restaurant] {
        guard cuisine != .all else {
            return restaurants
        }
        
        return restaurants.filter { restaurant in
            let cuisineLower = restaurant.cuisine.lowercased()
            return cuisine.keywords.contains { keyword in
                cuisineLower.contains(keyword)
            }
        }
    }
    
    func setCuisineFilter(_ cuisine: CuisineType) {
        selectedCuisineFilter = cuisine
    }
    
    func generateMockRestaurants(around location: CLLocationCoordinate2D) -> [Restaurant] {
        let mockData = [
            Restaurant(
                name: "The Garden Bistro",
                cuisine: "Italian, Mediterranean",
                cuisineType: "Italian",
                priceRange: "$$$",
                rating: 4.5,
                distance: 0.5,
                tags: ["italian", "mediterranean", "fine-dining", "pasta", "wine", "romantic"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude + 0.005,
                    longitude: location.longitude - 0.003
                ),
                address: "123 Main St, Downtown",
                phoneNumber: "(555) 123-4567",
                imageURL: "https://picsum.photos/seed/bistro/400/300.jpg",
                description: "Experience authentic Italian cuisine in a cozy garden setting. Fresh ingredients, traditional recipes, and excellent service.",
                isOpen: true
            ),
            Restaurant(
                name: "Burger Haven",
                cuisine: "American, Fast Food",
                cuisineType: "American",
                priceRange: "$$",
                rating: 4.3,
                distance: 1.2,
                tags: ["american", "burgers", "fast-food"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude + 0.001,
                    longitude: location.longitude - 0.008
                ),
                address: "789 Burger Street",
                phoneNumber: "(555) 345-6789",
                imageURL: "https://picsum.photos/seed/burger/400/300.jpg",
                description: "Juicy burgers and classic American comfort food. Casual atmosphere with quick service.",
                isOpen: true
            ),
            Restaurant(
                name: "Spice Garden",
                cuisine: "Indian, Vegetarian",
                cuisineType: "Indian",
                priceRange: "$$",
                rating: 4.4,
                distance: 0.9,
                tags: ["indian", "vegetarian", "spicy"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude - 0.006,
                    longitude: location.longitude - 0.004
                ),
                address: "321 Curry Lane",
                phoneNumber: "(555) 456-7890",
                imageURL: "https://picsum.photos/seed/indian/400/300.jpg",
                description: "Authentic Indian cuisine with vegetarian options. Aromatic spices and traditional cooking methods.",
                isOpen: true
            ),
            Restaurant(
                name: "Dragon Palace",
                cuisine: "Chinese, Asian",
                cuisineType: "Chinese",
                priceRange: "$$",
                rating: 4.4,
                distance: 1.5,
                tags: ["chinese", "asian", "noodles"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude + 0.008,
                    longitude: location.longitude + 0.002
                ),
                address: "654 Wok Street",
                phoneNumber: "(555) 567-8901",
                imageURL: "https://picsum.photos/seed/chinese/400/300.jpg",
                description: "Traditional Chinese dishes with modern flair. Fresh ingredients and bold flavors.",
                isOpen: true
            ),
            Restaurant(
                name: "Green Leaf Cafe",
                cuisine: "Vegetarian, Vegan",
                cuisineType: "Vegetarian",
                priceRange: "$",
                rating: 4.5,
                distance: 0.6,
                tags: ["vegetarian", "vegan", "healthy"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude - 0.002,
                    longitude: location.longitude + 0.009
                ),
                address: "987 Plant Road",
                phoneNumber: "(555) 678-9012",
                imageURL: "https://picsum.photos/seed/veggie/400/300.jpg",
                description: "Fresh vegetarian and vegan dishes using organic, locally-sourced ingredients.",
                isOpen: true
            ),
            Restaurant(
                name: "Steakhouse Elite",
                cuisine: "American, Meat",
                cuisineType: "American",
                priceRange: "$$$$",
                rating: 4.9,
                distance: 2.1,
                tags: ["steak", "american", "fine-dining"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude + 0.007,
                    longitude: location.longitude - 0.005
                ),
                address: "147 Meat Avenue",
                phoneNumber: "(555) 789-0123",
                imageURL: "https://picsum.photos/seed/steak/400/300.jpg",
                description: "Premium cuts of meat and fine dining experience. Perfect for special occasions.",
                isOpen: true
            ),
            Restaurant(
                name: "Pasta Paradise",
                cuisine: "Italian, Pasta",
                cuisineType: "Italian",
                priceRange: "$$$",
                rating: 4.6,
                distance: 1.3,
                tags: ["pasta", "italian", "dinner"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude - 0.004,
                    longitude: location.longitude - 0.007
                ),
                address: "258 Pasta Lane",
                phoneNumber: "(555) 890-1234",
                imageURL: "https://picsum.photos/seed/pasta/400/300.jpg",
                description: "Authentic Italian pasta dishes made fresh daily. Cozy atmosphere with extensive wine selection.",
                isOpen: true
            ),
            Restaurant(
                name: "Tokyo Express",
                cuisine: "Japanese, Ramen",
                cuisineType: "Japanese",
                priceRange: "$$",
                rating: 4.2,
                distance: 0.7,
                tags: ["japanese", "ramen", "noodles"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude + 0.004,
                    longitude: location.longitude + 0.003
                ),
                address: "369 Ramen Road",
                phoneNumber: "(555) 901-2345",
                imageURL: "https://picsum.photos/seed/ramen/400/300.jpg",
                description: "Quick and delicious Japanese ramen and bento boxes. Casual dining experience.",
                isOpen: true
            ),
            Restaurant(
                name: "Mediterranean Sun",
                cuisine: "Mediterranean, Greek",
                cuisineType: "Mediterranean",
                priceRange: "$$$",
                rating: 4.7,
                distance: 1.8,
                tags: ["mediterranean", "greek", "healthy"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude - 0.009,
                    longitude: location.longitude + 0.004
                ),
                address: "741 Olive Boulevard",
                phoneNumber: "(555) 012-3456",
                imageURL: "https://picsum.photos/seed/mediterranean/400/300.jpg",
                description: "Fresh Mediterranean cuisine with Greek specialties. Healthy options and beautiful ambiance.",
                isOpen: true
            ),
            Restaurant(
                name: "Café Milano",
                cuisine: "Coffee, European",
                cuisineType: "Cafe",
                priceRange: "$",
                rating: 4.4,
                distance: 0.3,
                tags: ["coffee", "pastries", "european"],
                coordinate: CLLocationCoordinate2D(
                    latitude: location.latitude + 0.002,
                    longitude: location.longitude + 0.001
                ),
                address: "555 Coffee Lane",
                phoneNumber: "(555) 567-8901",
                imageURL: "https://picsum.photos/seed/cafe/400/300.jpg",
                description: "Cozy coffee shop with European pastries, light meals, and artisanal coffee.",
                isOpen: true
            )
        ]
        
        return mockData.sorted { $0.distance < $1.distance }
    }
    
    private func filterRestaurants() {
        print("🔍 Filtering restaurants. Current filter: \(selectedCuisineFilter.rawValue)")
        if selectedCuisineFilter == .all {
            filteredRestaurants = restaurants
        } else {
            filteredRestaurants = restaurants.filter { 
                $0.cuisineType.lowercased() == selectedCuisineFilter.rawValue.lowercased()
            }
        }
        print("✅ Found \(filteredRestaurants.count) restaurants after filtering")
    }
    
    func loadRestaurants(near location: CLLocationCoordinate2D) {
        print("📍 Loading restaurants near location: \(location.latitude), \(location.longitude)")
        // Generate mock restaurants and sort by distance
        let newRestaurants = generateMockRestaurants(around: location)
        print("🍽️ Generated \(newRestaurants.count) mock restaurants")
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            print("🔄 Updating restaurants array with \(newRestaurants.count) items")
            // Preserve favorites by name when reloading
            let merged = newRestaurants.map { r -> Restaurant in
                var item = r
                item.isFavorite = self.favoriteNames.contains(item.name)
                return item
            }
            self.restaurants = merged
            // Force UI update
            self.objectWillChange.send()
            print("✅ Updated restaurants. Total: \(self.restaurants.count)")
        }
    }

    func toggleFavorite(_ restaurant: Restaurant) {
        guard let idx = restaurants.firstIndex(where: { $0.id == restaurant.id }) else { return }
        var updated = restaurants
        updated[idx].isFavorite.toggle()
        // Maintain a separate favorites set by name to survive reloads
        if updated[idx].isFavorite {
            favoriteNames.insert(updated[idx].name)
        } else {
            favoriteNames.remove(updated[idx].name)
        }
        restaurants = updated
    }
}
