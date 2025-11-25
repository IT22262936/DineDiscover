//
//  SlidingDetailCardModifier.swift
//  DineDiscover
//
//  Created by STUDENT on 2025-11-15.
//

import SwiftUI

struct SlidingDetailCardModifier<CardContent: View>: ViewModifier {
    @Binding var isCardVisible: Bool
    let cardHeight: CGFloat
    let content: () -> CardContent
    
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging: Bool = false
    
    private let dismissThreshold: CGFloat = 50
    
    func body(content: Content) -> some View {
        ZStack(alignment: .bottom) {
            // Main content
            content
            
            // Sliding card
            VStack {
                Spacer()
                
                VStack {
                    // Drag indicator
                    RoundedRectangle(cornerRadius: 2.5)
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 40, height: 5)
                        .padding(.top, 8)
                    
                    // Card content
                    self.content()
                        .frame(maxHeight: .infinity)
                }
                .frame(height: cardHeight)
                .background(Color(.systemBackground))
                .cornerRadius(16, corners: [.topLeft, .topRight])
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: -5)
                .offset(y: cardOffset)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            if value.translation.height > 0 { // Only allow downward drag
                                dragOffset = value.translation.height
                                isDragging = true
                            }
                        }
                        .onEnded { value in
                            isDragging = false
                            
                            // Check if drag exceeds dismiss threshold
                            if value.translation.height > dismissThreshold {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    isCardVisible = false
                                }
                            }
                            
                            // Reset drag offset
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                dragOffset = 0
                            }
                        }
                )
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isCardVisible)
                .animation(.spring(response: 0.3, dampingFraction: 0.9), value: dragOffset)
            }
            .edgesIgnoringSafeArea(.bottom)
        }
    }
    
    private var cardOffset: CGFloat {
        if !isCardVisible {
            return cardHeight + dragOffset
        } else if isDragging {
            return dragOffset
        } else {
            return 0
        }
    }
}

// Extension for rounded corners on specific corners
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// Extension to make the modifier easier to use
extension View {
    func slidingDetailCard<CardContent: View>(
        isCardVisible: Binding<Bool>,
        cardHeight: CGFloat,
        @ViewBuilder content: @escaping () -> CardContent
    ) -> some View {
        self.modifier(SlidingDetailCardModifier(
            isCardVisible: isCardVisible,
            cardHeight: cardHeight,
            content: content
        ))
    }
}
