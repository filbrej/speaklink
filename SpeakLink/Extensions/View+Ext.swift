//
//  View+Ext.swift
//  SpeakLink
//
//  Created by Filip Brej on 3/13/25.
//

import SwiftUI

// Helper view modifier to present the subscription overlay
extension View {
    func premiumFeatureOverlay(
        for feature: PremiumFeature,
        isPresented: Binding<Bool>,
        action: @escaping () -> Void = {}
    ) -> some View {
        self.overlay {
            if isPresented.wrappedValue {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        isPresented.wrappedValue = false
                    }
                
                SubscriptionOverlay(feature: feature, actionHandler: action)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(), value: isPresented.wrappedValue)
    }
}
