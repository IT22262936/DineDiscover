import CoreML
import Foundation

class RecommendationEngine: ObservableObject {
    @Published var recommendedRestaurants: [Restaurant] = []
    @Published var allRestaurants: [Restaurant] = []
    
    // Initialize with sample data
    init(restaurants: [Restaurant]) {
        self.allRestaurants = restaurants
    }
    
    // Overload that operates on a provided list (avoids any timing issues with allRestaurants updates)
    func getPersonalizedRecommendations(in restaurants: [Restaurant], preferredCuisines: [String], priceRange: String) -> [Restaurant] {
        let lowerSelected = Set(preferredCuisines.map { $0.lowercased() })
        let selectedTypes: [CuisineType] = CuisineType.allCases.filter { lowerSelected.contains($0.rawValue.lowercased()) }
        let selectedKeywords = Set(selectedTypes.flatMap { $0.keywords })
        
        return restaurants
            .filter { restaurant in
                let typeLower = restaurant.cuisineType.lowercased()
                let cuisineText = restaurant.cuisine.lowercased()
                let tagsLower = restaurant.tags.map { $0.lowercased() }
                
                let typeMatch = selectedTypes.isEmpty || selectedTypes.contains { $0.rawValue.lowercased() == typeLower }
                let keywordHit = !selectedTypes.isEmpty && selectedKeywords.contains { kw in
                    cuisineText.contains(kw) || tagsLower.contains(where: { $0.contains(kw) })
                }
                let cuisineMatches = selectedTypes.isEmpty ? true : (typeMatch || keywordHit)
                
                let priceMatches = restaurant.priceRange == priceRange
                return cuisineMatches && priceMatches
            }
            .sorted { $0.rating > $1.rating }
            .prefix(5)
            .map { $0 }
    }
    
    // Get recommendations based on selected restaurant
    func getRecommendations(basedOn restaurant: Restaurant) -> [Restaurant] {
        // Simple recommendation logic based on cuisine type and rating
        return allRestaurants
            .filter { $0.id != restaurant.id } // Don't recommend the same restaurant
            .filter { $0.cuisineType == restaurant.cuisineType } // Same cuisine type
            .sorted { $0.rating > $1.rating } // Higher rated first
            .prefix(3) // Top 3 recommendations
            .map { $0 }
    }
    
    // Get personalized recommendations based on user preferences
    func getPersonalizedRecommendations(preferredCuisines: [String], priceRange: String) -> [Restaurant] {
        guard !allRestaurants.isEmpty else { return [] }
        return getPersonalizedRecommendations(
            in: allRestaurants,
            preferredCuisines: preferredCuisines,
            priceRange: priceRange
        )
    }
    
    // Update recommendations based on user interaction
    func updateRecommendations(userSelected restaurant: Restaurant) {
        recommendedRestaurants = getRecommendations(basedOn: restaurant)
    }
}
