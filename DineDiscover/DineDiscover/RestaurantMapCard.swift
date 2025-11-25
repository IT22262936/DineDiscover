import SwiftUI
import MapKit
import UIKit
import CoreLocation

struct RestaurantMapCard: View {
    let restaurant: Restaurant
    let onDismiss: () -> Void
    let onLocateMe: () -> Void
    
    @EnvironmentObject var restaurantManager: RestaurantManager
    @EnvironmentObject var locationManager: LocationManager
    @State private var showingCallConfirmation = false
    
    private var isFavorite: Bool {
        restaurantManager.restaurants.first(where: { $0.id == restaurant.id })?.isFavorite ?? restaurant.isFavorite
    }
    
    private var distanceText: String {
        if let loc = locationManager.location?.coordinate {
            let user = CLLocation(latitude: loc.latitude, longitude: loc.longitude)
            let dest = CLLocation(latitude: restaurant.coordinate.latitude, longitude: restaurant.coordinate.longitude)
            let meters = user.distance(from: dest)
            let km = meters / 1000.0
            return String(format: "%.2f km away", km)
        }
        return String(format: "%.1f km away", restaurant.distance)
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                AsyncImage(url: URL(string: restaurant.imageURL ?? "https://picsum.photos/seed/restaurant/400/200.jpg")) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                }
                .frame(height: 150)
                .clipped()
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(restaurant.name)
                            .font(.title3)
                            .fontWeight(.bold)
                        Spacer()
                        Button(action: {
                            // Identify my current place: center map via callback and ensure permissions/location
                            if locationManager.location == nil {
                                locationManager.getCurrentLocation()
                            }
                            onLocateMe()
                        }) {
                            Image(systemName: "location.circle")
                                .foregroundColor(.blue)
                                .font(.system(size: 18, weight: .semibold))
                                .accessibilityLabel("My Location")
                        }
                        .buttonStyle(.plain)
                        Button(action: { restaurantManager.toggleFavorite(restaurant) }) {
                            Image(systemName: isFavorite ? "heart.fill" : "heart")
                                .foregroundColor(isFavorite ? .red : .gray)
                                .font(.system(size: 18, weight: .semibold))
                        }
                        .buttonStyle(.plain)
                    }
                    
                    Text(restaurant.cuisine)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    HStack(spacing: 16) {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                            Text(String(format: "%.1f", restaurant.rating))
                        }
                        HStack(spacing: 4) {
                            Image(systemName: "location.fill")
                            Text(distanceText)
                        }
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                            Text(restaurant.isOpen ? "Open" : "Closed")
                                .foregroundColor(restaurant.isOpen ? .green : .red)
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    
                    Text(restaurant.description)
                        .font(.body)
                        .lineLimit(3)
                    
                    HStack(spacing: 12) {
                        Button(action: { showingCallConfirmation = true }) {
                            Label("Call", systemImage: "phone")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        
                        Button(action: { openGoogleMaps(to: restaurant) }) {
                            Label("Directions", systemImage: "map")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        
                        Button(action: onDismiss) {
                            Label("Close", systemImage: "chevron.down")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(.horizontal)
            }
        }
        .background(Color(.systemBackground))
        .cornerRadius(16, corners: [.topLeft, .topRight])
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: -5)
        .confirmationDialog("Call Restaurant", isPresented: $showingCallConfirmation) {
            Button("Call \(restaurant.phoneNumber)") { makePhoneCall() }
            Button("Cancel", role: .cancel) { }
        }
    }
    
    private func makePhoneCall() {
        guard let phoneURL = URL(string: "tel:\(restaurant.phoneNumber)") else { return }
        if UIApplication.shared.canOpenURL(phoneURL) {
            UIApplication.shared.open(phoneURL)
        }
    }
    
    private func openGoogleMaps(to restaurant: Restaurant) {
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
        
        // Web fallback (will ask for current location if allowed)
        let originWeb = originCoord ?? "Current+Location"
        if let web = URL(string: "https://www.google.com/maps/dir/?api=1&origin=\(originWeb)&destination=\(dest)&travelmode=driving") {
            UIApplication.shared.open(web)
        }
    }
}

#Preview {
    RestaurantMapCard(
        restaurant: Restaurant(
            name: "Preview Resto",
            cuisine: "Italian",
            cuisineType: "Italian",
            priceRange: "$$$",
            rating: 4.6,
            distance: 1.2,
            tags: ["pasta"],
            coordinate: CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612),
            address: "123 Main",
            phoneNumber: "+94112345678",
            imageURL: nil,
            description: "Nice place",
            isOpen: true
        ),
        onDismiss: {},
        onLocateMe: {}
    )
    .environmentObject(RestaurantManager())
    .environmentObject(LocationManager())
}
