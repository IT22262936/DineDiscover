import SwiftUI
import CoreLocation

struct RecommendationsView: View {
    @ObservedObject var recommendationEngine: RecommendationEngine
    @EnvironmentObject var restaurantManager: RestaurantManager
    @EnvironmentObject var locationManager: LocationManager
    var onRestaurantSelect: (Restaurant) -> Void = { _ in }
    @State private var selectedCuisines: Set<String> = []
    @State private var selectedPriceRange = "$$"
    
    let priceRanges = ["$", "$$", "$$$", "$$$$"]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
                // Cuisine Selection
                Text("Select your preferred cuisines:")
                    .font(.headline)
                    .padding(.horizontal)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(CuisineType.allCases.filter { $0 != .all }, id: \.self) { cuisine in
                            CuisineChip(
                                cuisine: cuisine,
                                isSelected: selectedCuisines.contains(cuisine.rawValue)
                            ) {
                                if selectedCuisines.contains(cuisine.rawValue) {
                                    selectedCuisines.remove(cuisine.rawValue)
                                } else {
                                    selectedCuisines.insert(cuisine.rawValue)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                
                // Price Range Selection
                Text("Select price range:")
                    .font(.headline)
                    .padding(.horizontal)
                
                Picker("Price Range", selection: $selectedPriceRange) {
                    ForEach(priceRanges, id: \.self) { range in
                        Text(range).tag(range)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                
                
                // Recommended Restaurants List
                List {
                    Section(header: Text("Recommended For You")) {
                        if recommendationEngine.recommendedRestaurants.isEmpty {
                            Text("Select your preferences to see recommendations")
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity, alignment: .center)
                        } else {
                            ForEach(recommendationEngine.recommendedRestaurants) { restaurant in
                                RestaurantRow(restaurant: restaurant)
                                    .contentShape(Rectangle())
                                    .onTapGesture { onRestaurantSelect(restaurant) }
                            }
                        }
                    }
                }
                .listStyle(PlainListStyle())
        }
        .navigationTitle("Recommendations")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: selectedCuisines) { _, _ in
            let base = restaurantManager.restaurants
            recommendationEngine.recommendedRestaurants = recommendationEngine.getPersonalizedRecommendations(
                in: base,
                preferredCuisines: Array(selectedCuisines),
                priceRange: selectedPriceRange
            )
        }
        .onChange(of: selectedPriceRange) { _, _ in
            let base = restaurantManager.restaurants
            recommendationEngine.recommendedRestaurants = recommendationEngine.getPersonalizedRecommendations(
                in: base,
                preferredCuisines: Array(selectedCuisines),
                priceRange: selectedPriceRange
            )
        }
        .onAppear {
            if restaurantManager.restaurants.isEmpty {
                if let loc = locationManager.location?.coordinate {
                    restaurantManager.loadRestaurants(near: loc)
                } else {
                    let fallback = CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612)
                    restaurantManager.loadRestaurants(near: fallback)
                }
            }
            recommendationEngine.allRestaurants = restaurantManager.restaurants
            // Compute initial recommendations with current filters
            recommendationEngine.recommendedRestaurants = recommendationEngine.getPersonalizedRecommendations(
                in: restaurantManager.restaurants,
                preferredCuisines: Array(selectedCuisines),
                priceRange: selectedPriceRange
            )
        }
        .onChange(of: restaurantManager.restaurants) { oldValue, newValue in
            recommendationEngine.allRestaurants = newValue
            // Recompute with current filters whenever data updates
            recommendationEngine.recommendedRestaurants = recommendationEngine.getPersonalizedRecommendations(
                in: newValue,
                preferredCuisines: Array(selectedCuisines),
                priceRange: selectedPriceRange
            )
        }
    }
}

struct CuisineChip: View {
    let cuisine: CuisineType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: cuisine.icon)
                Text(cuisine.rawValue)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(isSelected ? Color.blue : Color.gray.opacity(0.2))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(20)
        }
    }
}

struct RestaurantRow: View {
    let restaurant: Restaurant
    @EnvironmentObject var restaurantManager: RestaurantManager
    
    private var isFavorite: Bool {
        restaurantManager.restaurants.first(where: { $0.id == restaurant.id })?.isFavorite ?? restaurant.isFavorite
    }
    
    var body: some View {
        HStack(alignment: .top) {
            if let imageUrl = restaurant.imageURL, let url = URL(string: imageUrl) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 60, height: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                } placeholder: {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 60, height: 60)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(restaurant.name)
                    .font(.headline)
                
                HStack {
                    Text(restaurant.cuisine)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                        Text(String(format: "%.1f", restaurant.rating))
                            .font(.subheadline)
                    }
                }
                
                Text(restaurant.priceRange)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: {
                restaurantManager.toggleFavorite(restaurant)
            }) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .foregroundColor(isFavorite ? .red : .gray)
            }
            .buttonStyle(.plain)
            
            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
                .font(.caption)
        }
        .padding(.vertical, 8)
    }
}
