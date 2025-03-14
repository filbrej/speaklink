//
//  SubscriptionScreen.swift
//  SpeakLink
//
//  Created by Filip Brej
//

import SwiftUI
import StoreKit

struct SubscriptionScreen: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedTier: SubscriptionTier = .monthly
    @State private var isPurchasing = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    // Add a callback for successful subscription
    var onSubscribe: (() -> Void)?
    
    private let gradientStart = Color(red: 0.1, green: 0.2, blue: 0.45)
    private let gradientEnd = Color(red: 0.3, green: 0.4, blue: 0.9)
    
    // Determine if we should use vertical layout based on dynamic type size
    private var useVerticalLayout: Bool {
        return dynamicTypeSize >= .xxxLarge
    }
    
    // Determine if scrolling should be enabled
    private var enableScrolling: Bool {
        return dynamicTypeSize > .xLarge
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(gradient: Gradient(colors: [gradientStart, gradientEnd]),
                              startPoint: .topLeading, 
                              endPoint: .bottomTrailing)
                    .ignoresSafeArea()
                
                if enableScrolling {
                    ScrollView {
                        VStack(spacing: 25) {
                            headerView
                            
                            featureList
                            
                            subscriptionOptions
                            
                            purchaseButton
                            
                            footerLinks
                        }
                        .padding()
                    }
                } else {
                    VStack(spacing: 25) {
                        headerView
                        
                        featureList
                        
                        subscriptionOptions
                        
                        purchaseButton
                        
                        footerLinks
                    }
                    .padding()
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(.white)
                    }
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { showError = false }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private var headerView: some View {
        VStack(spacing: 8) {
            Text("SpeakLink Premium")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.white)
            
            Text("Unlock all features")
                .font(.headline)
                .foregroundColor(.white.opacity(0.8))
                .padding(.bottom, 5)
        }
        .padding(.top, 20)
    }
    
    private var featureList: some View {
        VStack(alignment: .leading, spacing: 15) {
            FeatureRow(icon: "text.bubble.fill", text: "Unlimited custom phrases")
            FeatureRow(icon: "paintbrush.fill", text: "Advanced drawing tools")
            FeatureRow(icon: "star.fill", text: "Favorite phrases")
        }
        .padding(.vertical, 10)
    }
    
    private var subscriptionOptions: some View {
        VStack(spacing: 15) {
            Text("Choose your plan")
                .font(.headline)
                .foregroundColor(.white)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            
            if useVerticalLayout {
                VStack(spacing: 15) {
                    ForEach(SubscriptionTier.allCases, id: \.self) { tier in
                        SubscriptionOptionCard(
                            tier: tier,
                            isSelected: selectedTier == tier,
                            price: store.getProductForTier(tier)?.displayPrice ?? "...",
                            onTap: {
                                withAnimation(.spring()) {
                                    selectedTier = tier
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 5)
            } else {
                HStack(spacing: 10) {
                    ForEach(SubscriptionTier.allCases, id: \.self) { tier in
                        SubscriptionOptionCard(
                            tier: tier,
                            isSelected: selectedTier == tier,
                            price: store.getProductForTier(tier)?.displayPrice ?? "...",
                            onTap: {
                                withAnimation(.spring()) {
                                    selectedTier = tier
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 5)
            }
        }
    }
    
    private var purchaseButton: some View {
        Button {
            Task {
                await purchaseSubscription()
            }
        } label: {
            HStack {
                if isPurchasing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .padding(.trailing, 5)
                }
                
                Text(isPurchasing ? "Processing..." : "Subscribe Now")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.blue)
                    .shadow(color: Color.black.opacity(0.2), radius: 5, x: 0, y: 2)
            )
        }
        .disabled(isPurchasing)
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }
    
    private var footerLinks: some View {
        VStack(spacing: 15) {
            Button {
                Task {
                    await restorePurchases()
                }
            } label: {
                Text("Restore Purchases")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
            }
            
            Text("Subscription automatically renews unless canceled at least 24 hours before the end of the current period. You can cancel anytime in your App Store settings.")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
        }
        .padding(.top, 10)
    }
    
    private func purchaseSubscription() async {
        guard let product = store.getProductForTier(selectedTier) else {
            errorMessage = "Product not available. Please try again later."
            showError = true
            return
        }
        
        isPurchasing = true
        
        do {
            try await store.purchase(product)
            isPurchasing = false
            
            // Call the onSubscribe callback before dismissing
            onSubscribe?()
            dismiss()
        } catch {
            isPurchasing = false
            errorMessage = "Purchase failed: \(error.localizedDescription)"
            showError = true
        }
    }
    
    private func restorePurchases() async {
        isPurchasing = true
        
        await store.restorePurchases()
        
        isPurchasing = false
        
        if store.isSubscribed() {
            // Also call the onSubscribe callback when restoring a subscription
            onSubscribe?()
            dismiss()
        } else {
            errorMessage = "No purchases found to restore."
            showError = true
        }
    }
}

// Supporting Views
struct FeatureRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(.white)
                .frame(width: 30, height: 30)
                .background(Circle().fill(Color.blue.opacity(0.3)))
            
            Text(text)
                .foregroundColor(.white)
            
            Spacer()
        }
    }
}

struct SubscriptionOptionCard: View {
    let tier: SubscriptionTier
    let isSelected: Bool
    let price: String
    let onTap: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        VStack(spacing: 10) {
            Text(tier.displayName)
                .font(.headline)
                .foregroundColor(.white)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            
            Text(price)
                .font(.title.bold())
                .foregroundColor(.white)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            
            if tier == .yearly {
                Text("Best value")
                    .font(.caption)
                    .foregroundColor(.yellow)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.yellow.opacity(0.3)))
                    .fixedSize(horizontal: true, vertical: false)
            } else {
                Text(tier.duration)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.blue.opacity(0.5) : Color.white.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                )
        )
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .onTapGesture(perform: onTap)
    }
}

#Preview {
    SubscriptionScreen()
        .environmentObject(Store())
} 
