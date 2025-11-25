# DineDiscover

DineDiscover is an iOS app built with SwiftUI that helps users discover nearby restaurants using an interactive map, location services, and a simple recommendation engine.

## Features

- **Interactive Map**
  - Displays nearby restaurants using `MapView`.
  - Shows key details via custom map annotations and cards.

- **Restaurant Recommendations**
  - Uses `RecommendationEngine` to suggest restaurants based on simple heuristics.
  - `RecommendationsView` presents recommended places in a scrollable list.

- **Search & Filtering**
  - `SearchManager` manages basic search/filter logic for restaurants.

- **Location Support**
  - `LocationManager` handles user location updates and authorization.

- **Reusable UI Components**
  - `RestaurantMapCard`, `SlidingDetailCardModifier`, and related views provide reusable UI building blocks.

## Project Structure

- `DineDiscover/`
  - `DineDiscoverApp.swift` – App entry point.
  - `ContentView.swift` – Root SwiftUI view used at launch.
  - `SplashView.swift` – Optional splash/intro experience.
  - `MapView.swift` – Main map interface and restaurant markers.
  - `Restaurant.swift` – Restaurant data model and sample data.
  - `RecommendationEngine.swift` – Recommendation logic.
  - `RecommendationsView.swift` – List of recommended restaurants.
  - `RestaurantMapCard.swift` – Map annotation card UI.
  - `LocationManager.swift` – Location handling logic.
  - `SearchManager.swift` – Search and filtering logic.
  - `SlidingDetailCardModifier.swift` – View modifier for sliding detail card UI.
  - `TestCardView.swift` – Test/demo view for cards.
  - `Assets.xcassets/` – App icons, colors, and image assets.

- `DineDiscover.xcodeproj` – Xcode project file.
- `DineDiscoverTests/` – Unit tests (if any defined).
- `DineDiscoverUITests/` – UI tests (if any defined).

## Requirements

- **Xcode**: 15 or later (recommended)
- **iOS Deployment Target**: 17.0 or later (adjust as configured in the project)
- **Language**: Swift, SwiftUI

## Getting Started

1. Open `DineDiscover.xcodeproj` in Xcode.
2. Select the `DineDiscover` scheme.
3. Choose an iOS Simulator (or a connected device).
4. Press **Run** (⌘R) to build and launch the app.

## Customization

- **Restaurant Data**: Update or extend the model and sample data in `Restaurant.swift`.
- **Recommendation Logic**: Modify `RecommendationEngine.swift` to adjust how recommendations are scored and sorted.
- **UI Styling**: Tweak layouts and colors in the SwiftUI views (e.g., `MapView`, `RestaurantMapCard`, `RecommendationsView`).

## Notes

This README is a starting point. You can expand it with screenshots, more detailed architecture notes, or implementation details as the project evolves.
