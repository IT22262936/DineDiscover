//
//  TestCardView.swift
//  DineDiscover
//
//  Created by STUDENT on 2025-11-15.
//

import SwiftUI
import MapKit

struct TestCardView: View {
    @State private var isCardVisible: Bool = false
    let cardHeight: CGFloat = 300
    
    var body: some View {
        ZStack {
            // Main background view
            Color.blue
                .ignoresSafeArea()
            
            VStack {
                Text("Main Map View")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding()
                
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        isCardVisible.toggle()
                    }
                }) {
                    Text(isCardVisible ? "Hide Card" : "Show Card")
                        .font(.headline)
                        .foregroundColor(.blue)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(10)
                }
                .padding()
                
                Spacer()
            }
        }
        .slidingDetailCard(
            isCardVisible: $isCardVisible,
            cardHeight: cardHeight
        ) {
            // Restaurant Detail View content
            RestaurantDetailView(restaurant: Restaurant(
                name: "The Garden Bistro",
                cuisine: "Sri Lankan, International",
                cuisineType: "Sri Lankan",
                priceRange: "$$$",
                rating: 4.8,
                distance: 0.5,
                tags: ["sri lankan", "international", "fine-dining"],
                coordinate: CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612),
                address: "123 Galle Road, Colombo",
                phoneNumber: "+94 11 234 5678",
                imageURL: "https://picsum.photos/seed/colombo-bistro/400/300.jpg",
                description: "Experience authentic Sri Lankan cuisine with a modern twist. Located in the heart of Colombo with fresh ingredients and traditional recipes.",
                isOpen: true
            )) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    isCardVisible = false
                }
            }
        }
    }
}

struct RestaurantDetailView: View {
    let restaurant: Restaurant
    let onDismiss: () -> Void
    
    @EnvironmentObject var restaurantManager: RestaurantManager
    @State private var showingCallConfirmation = false
    private var isFavorite: Bool {
        restaurantManager.restaurants.first(where: { $0.id == restaurant.id })?.isFavorite ?? restaurant.isFavorite
    }
    
    private func makePhoneCall() {
        guard let phoneURL = URL(string: "tel:\(restaurant.phoneNumber)") else {
            print("❌ Invalid phone number format")
            return
        }
        
        if UIApplication.shared.canOpenURL(phoneURL) {
            UIApplication.shared.open(phoneURL) { success in
                if success {
                    print("✅ Phone app opened successfully")
                } else {
                    print("❌ Failed to open phone app")
                }
            }
        } else {
            print("❌ Device cannot make phone calls")
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Restaurant Image
            AsyncImage(url: URL(string: restaurant.imageURL ?? "https://picsum.photos/seed/restaurant/400/200.jpg")) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.gray)
                    )
            }
            .frame(height: 150)
            .clipped()
            
            // Restaurant Info
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(restaurant.name)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                        Text(String(format: "%.1f", restaurant.rating))
                            .fontWeight(.medium)
                    }
                }
                
                Text(restaurant.cuisine)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack(spacing: 16) {
                    Label(String(format: "%.1f mi", restaurant.distance), systemImage: "location")
                    Label(restaurant.isOpen ? "Open" : "Closed", systemImage: "clock")
                        .foregroundColor(restaurant.isOpen ? .green : .red)
                }
                .font(.caption)
                .foregroundColor(.secondary)
                
                Text(restaurant.description)
                    .font(.body)
                    .lineLimit(3)
                
                // Action Buttons
                HStack(spacing: 12) {
                    Button(action: {
                        showingCallConfirmation = true
                    }) {
                        Label("Call", systemImage: "phone")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    
                    Button(action: {
                        // Get directions
                        let mapItem = MKMapItem(placemark: MKPlacemark(coordinate: restaurant.coordinate))
                        mapItem.name = restaurant.name
                        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
                    }) {
                        Label("Directions", systemImage: "car")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button(action: {
                        restaurantManager.toggleFavorite(restaurant)
                    }) {
                        Label(isFavorite ? "Favorited" : "Favorite", systemImage: isFavorite ? "heart.fill" : "heart")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(isFavorite ? .red : .gray)
                }
            }
            .padding(.horizontal)
            
            Spacer()
        }
        .background(Color(.systemBackground))
        .cornerRadius(16, corners: [.topLeft, .topRight])
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: -5)
        .confirmationDialog("Call Restaurant", isPresented: $showingCallConfirmation) {
            Button("Call \(restaurant.phoneNumber)") {
                makePhoneCall()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Would you like to call \(restaurant.name)?")
        }
        .background(Color(.systemBackground))
    }
}

#Preview {
    TestCardView()
        .environmentObject(RestaurantManager())
}
