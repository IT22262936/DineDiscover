//
//  ContentView.swift
//  DineDiscover
//
//  Created by STUDENT on 2025-11-15.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        MapView()
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(LocationManager())
            .environmentObject(RestaurantManager())
    }
}
