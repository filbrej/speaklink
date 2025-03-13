//
//  View+Ext.swift
//  SpeakLink
//
//  Created by Filip Brej on 3/13/25.
//

import SwiftUI

extension View {
    func premiumFeatureOverlay(
        for feature: PremiumFeature,
        isPresented: Binding<Bool>,
        dismissHandler: @escaping () -> Void = {}
    ) -> some View {
        self.overlay {
            if isPresented.wrappedValue {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        isPresented.wrappedValue = false
                    }
                
                SubscriptionOverlay(feature: feature, dismissHandler: dismissHandler)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3, bounce: 0.3), value: isPresented.wrappedValue)
    }
}
