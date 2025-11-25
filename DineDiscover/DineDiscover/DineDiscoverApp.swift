//
//  DineDiscoverApp.swift
//  DineDiscover
//
//  Created by STUDENT on 2025-11-15.
//

import SwiftUI

@main
struct DineDiscoverApp: App {
    @StateObject private var locationManager = LocationManager()
    @StateObject private var restaurantManager = RestaurantManager()
    @StateObject private var recommendationEngine = RecommendationEngine(restaurants: [])
    @State private var showSplash = true
    
    var body: some Scene {
        WindowGroup {
            if showSplash {
                SplashView()
                    .onAppear {
                        // Hide splash screen after 3 seconds
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                showSplash = false
                            }
                        }
                    }
            } else {
                MainTabView()
                    .environmentObject(locationManager)
                    .environmentObject(restaurantManager)
                    .environmentObject(recommendationEngine)
            }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var locationManager: LocationManager
    @EnvironmentObject var restaurantManager: RestaurantManager
    @EnvironmentObject var recommendationEngine: RecommendationEngine
    @State private var tabSelection: Int = 0
    
    var body: some View {
        TabView(selection: $tabSelection) {
            // Map View Tab
            NavigationView {
                MapView()
                    .navigationTitle("Discover")
            }
            .tabItem {
                Label("Discover", systemImage: "map")
            }
            .tag(0)
            
            // Recommendations Tab
            NavigationView {
                RecommendationsView(
                    recommendationEngine: recommendationEngine,
                    onRestaurantSelect: { restaurant in
                        // Set the selected restaurant and switch to Discover tab
                        restaurantManager.selectedRestaurant = restaurant
                        tabSelection = 0
                    }
                )
            }
            .tabItem {
                Label("For You", systemImage: "sparkles")
            }
            .tag(1)
            
            // Favorites Tab
            NavigationView {
                FavoritesView(onRestaurantSelect: { restaurant in
                    restaurantManager.selectedRestaurant = restaurant
                    tabSelection = 0
                })
            }
            .tabItem {
                Label("Favorites", systemImage: "heart")
            }
            .tag(2)
        }
        .onAppear {
            // Ensure restaurants are loaded once location is available
            if restaurantManager.restaurants.isEmpty, let location = locationManager.location?.coordinate {
                restaurantManager.loadRestaurants(near: location)
            }
            // Keep recommendations in sync
            recommendationEngine.allRestaurants = restaurantManager.restaurants
        }
    }
}

// Placeholder for Favorites View
struct FavoritesView: View {
    @EnvironmentObject var restaurantManager: RestaurantManager
    var onRestaurantSelect: (Restaurant) -> Void = { _ in }
    
    var favoriteRestaurants: [Restaurant] {
        restaurantManager.restaurants.filter { $0.isFavorite }
    }
    
    var body: some View {
        Group {
            if favoriteRestaurants.isEmpty {
                VStack {
                    Image(systemName: "heart.slash")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                        .padding()
                    Text("No favorites yet")
                        .font(.headline)
                    Text("Tap the heart icon to add restaurants to your favorites")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(favoriteRestaurants) { restaurant in
                        RestaurantRow(restaurant: restaurant)
                            .contentShape(Rectangle())
                            .onTapGesture { onRestaurantSelect(restaurant) }
                            .swipeActions {
                                Button(role: .destructive) {
                                    restaurantManager.toggleFavorite(restaurant)
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            let restaurant = favoriteRestaurants[index]
                            restaurantManager.toggleFavorite(restaurant)
                        }
                    }
                }
            }
        }
        .navigationTitle("Favorites")
        .toolbar {
            EditButton()
        }
    }
}
