//
//  SubscriptionOverlay.swift
//  SpeakLink
//
//  Created by Filip Brej
//

import SwiftUI

struct SubscriptionOverlay: View {
    @State private var showSubscriptionScreen = false
    let feature: PremiumFeature
    let dismissHandler: () -> Void
    
    var body: some View {
        VStack(spacing: 25) {
            // Icon
            Image(systemName: feature.iconName)
                .font(.system(size: 60))
                .foregroundColor(Color.purple)
                .padding()
                .background(
                    Circle()
                        .fill(Color.purple.opacity(0.2))
                        .frame(width: 120, height: 120)
                )
            
            // Title
            Text(title)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            
            // Description
            Text(feature.description)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
            
            // Buttons
            VStack(spacing: 15) {
                Button {
                    showSubscriptionScreen = true
                } label: {
                    Text("Upgrade to Premium")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple)
                        .cornerRadius(12)
                }
                
                Button {
                    dismissHandler()
                } label: {
                    Text("Maybe Later")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.top, 10)
        }
        .padding(30)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
        )
        .padding(.horizontal, 30)
        .fullScreenCover(isPresented: $showSubscriptionScreen) {
            SubscriptionScreen(onSubscribe: {
                // Dismiss the overlay when subscription is successful
                dismissHandler()
            })
        }
    }
    
    private var title: String {
        switch feature {
        case .unlimitedCustomPhrases:
            return "Premium Feature: Unlimited Custom Phrases"
        case .drawingTools:
            return "Premium Feature: Advanced Drawing Tools"
        case .favorites:
            return "Premium Feature: Favorite Phrases"
        }
    }
}

#Preview {
    Color.clear
        .overlay {
            SubscriptionOverlay(
                feature: .drawingTools,
                dismissHandler: {}
            )
        }
}
