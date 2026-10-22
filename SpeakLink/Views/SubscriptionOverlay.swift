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
        VStack(spacing: 20) {
            Image(systemName: feature.iconName)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 96, height: 96)
                .background(Theme.premiumGradient, in: Circle())
                .shadow(color: .purple.opacity(0.35), radius: 16, y: 8)
            
            VStack(spacing: 8) {
                PremiumBadge()
                
                Text(feature.title)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                
                Text(feature.description)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            
            VStack(spacing: 12) {
                Button {
                    showSubscriptionScreen = true
                } label: {
                    Text("Unlock SpeakLink Pro")
                }
                .buttonStyle(PrimaryButtonStyle(gradient: Theme.premiumGradient))
                
                Button("Maybe Later") {
                    dismissHandler()
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(minHeight: 44)
            }
        }
        .padding(28)
        .frame(maxWidth: 420)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadius + 6, style: .continuous)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
        )
        .padding(.horizontal, 24)
        .fullScreenCover(isPresented: $showSubscriptionScreen) {
            SubscriptionScreen(onSubscribe: {
                // Dismiss the overlay when subscription is successful
                dismissHandler()
            })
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
