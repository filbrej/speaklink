//
//  Store.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/24.
//

import Foundation
import StoreKit

enum SubscriptionTier: String, CaseIterable {
    case monthly = "com.filipbrej.speaklink.monthly"
    case yearly = "com.filipbrej.speaklink.yearly"
    case lifetime = "com.filipbrej.speaklink.lifetimeAccess"
    
    var displayName: String {
        switch self {
        case .monthly: return "Monthly"
        case .yearly: return "Yearly"
        case .lifetime: return "Lifetime"
        }
    }
    
    var duration: String {
        switch self {
        case .monthly: return "per month"
        case .yearly: return "per year"
        case .lifetime: return "Lifetime Access"
        }
    }
}

enum PremiumFeature: CaseIterable {
    case unlimitedCustomPhrases
    case drawingTools
    case favorites
    case savedPhrases
    case voiceCustomization
    
    var iconName: String {
        switch self {
        case .unlimitedCustomPhrases:
            "text.bubble.fill"
        case .drawingTools:
            "paintbrush.fill"
        case .favorites:
            "star.fill"
        case .savedPhrases:
            "square.grid.2x2.fill"
        case .voiceCustomization:
            "person.wave.2.fill"
        }
    }
    
    var title: String {
        switch self {
        case .unlimitedCustomPhrases: "Unlimited Typed Phrases"
        case .drawingTools: "Pro Drawing Tools"
        case .favorites: "Favorite Phrases"
        case .savedPhrases: "Unlimited My Phrases"
        case .voiceCustomization: "Choose Your Voice"
        }
    }
    
    var description: String {
        switch self {
        case .unlimitedCustomPhrases:
            return "Type and speak as many of your own phrases as you need, every day."
        case .drawingTools:
            return "Every color, brush and paper style, plus saving and sharing your drawings."
        case .favorites:
            return "Star the phrases you use most and find them in one tap."
        case .savedPhrases:
            return "Save as many of your own phrases as you like and speak them from Quick Speak."
        case .voiceCustomization:
            return "Pick any voice on your device, including enhanced voices, and adjust the pitch."
        }
    }
}

@MainActor
final class Store: ObservableObject {
    
    private var productIds: [String] = SubscriptionTier.allCases.map { $0.rawValue }
    
    @Published private(set) var products: [Product] = []
    @Published private(set) var activeTransactions = Set<Transaction>()
    @Published private(set) var subscriptionStatus: SubscriptionStatus = .notSubscribed
    @Published private(set) var hasLifetimeAccess = false
    
    enum SubscriptionStatus {
        case notSubscribed
        case subscribed(expirationDate: Date, tier: SubscriptionTier)
    }
        
    private var updates: Task<Void, Never>?

    init() { 
        updates = Task {
            for await update in Transaction.updates {
                if let transaction = try? update.payloadValue {
                    await transaction.finish()
                }
                // Covers purchases from other devices, renewals and refunds
                await fetchActiveTransactions()
            }
        }

        Task {
            await fetchProducts()
            await fetchActiveTransactions()
        }
    }
    
    deinit {
        updates?.cancel()
    }
    
    func fetchActiveTransactions() async {
        var activeTransactions: Set<Transaction> = []
        
        for await entitlement in Transaction.currentEntitlements {
            if let transaction = try? entitlement.payloadValue {
                activeTransactions.insert(transaction)
            }
        }
        
        self.activeTransactions = activeTransactions
        await updateSubscriptionStatus()
    }
    
    func fetchProducts() async {
        do {
            let products = try await Product.products(for: productIds)
            self.products = products.sorted { $0.price < $1.price }
        } catch {
            products = []
        }
    }
    
    func purchase(_ product: Product) async throws {
        let result = try await product.purchase()
        
        switch result {
        case .success(let verificationResult):
            if let transaction = try? verificationResult.payloadValue {
                await transaction.finish()
            }
            await fetchActiveTransactions()
        case .userCancelled, .pending:
            break
        @unknown default:
            break
        }
    }
    
    func updateSubscriptionStatus() async {
        var latestExpirationDate: Date?
        var currentTier: SubscriptionTier?
        var foundLifetime = false

        for transaction in activeTransactions {
            guard transaction.revocationDate == nil else { continue }

            guard transaction.productID != SubscriptionTier.lifetime.rawValue else {
                foundLifetime = true
                continue
            }
            
            // Check if this transaction corresponds to a subscription tier
            guard let tier = SubscriptionTier.allCases.first(where: { $0.rawValue == transaction.productID }) else { continue }
            
            guard let expirationDate = transaction.expirationDate, expirationDate > Date() else { continue }
            
            if latestExpirationDate == nil || expirationDate > latestExpirationDate! {
                latestExpirationDate = expirationDate
                currentTier = tier
            }
        }
        
        if let expirationDate = latestExpirationDate, let tier = currentTier {
            self.subscriptionStatus = .subscribed(expirationDate: expirationDate, tier: tier)
        } else {
            self.subscriptionStatus = .notSubscribed
        }

        // Recomputed every time so a refunded lifetime purchase is re-locked
        hasLifetimeAccess = foundLifetime
    }
    
    func isSubscribed() -> Bool {
        guard !hasLifetimeAccess else { return true }
        
        switch subscriptionStatus {
        case .notSubscribed:
            return false
        case .subscribed:
            return true
        }
    }
    
    func getProductForTier(_ tier: SubscriptionTier) -> Product? {
        return products.first { $0.id == tier.rawValue }
    }
    
    func restorePurchases() async {
        do {
            try await AppStore.sync()
            await fetchActiveTransactions()
        } catch {
            print("Failed to restore purchases: \(error)")
        }
    }
    
    // Checks if a premium feature is locked based on subscription status and usage limits
    func isFeatureLocked(_ feature: PremiumFeature) -> Bool {
        switch feature {
        case .unlimitedCustomPhrases:
            guard !isSubscribed() else { return false }
            
            // Check if user has reached the daily limit
            let usedToday = UserDefaults.standard.integer(forKey: AppStorageKeys.customPhrasesUsedToday)
            let lastUsageDate = UserDefaults.standard.object(forKey: AppStorageKeys.lastCustomPhraseDate) as? Date ?? Date.distantPast
            
            // Reset counter if it's a new day
            let isNewDay = !Calendar.current.isDateInToday(lastUsageDate)

            if isNewDay {
                UserDefaults.standard.set(0, forKey: AppStorageKeys.customPhrasesUsedToday)
                return false
            }
            
            // Free users get Constants.amountOfFreePhrases custom phrases per day
            return usedToday >= Constants.amountOfFreePhrases
        case .drawingTools:
            return !isSubscribed()
        case .favorites:
            return !isSubscribed()
        case .savedPhrases:
            guard !isSubscribed() else { return false }
            return UserDefaults.standard.loadSavedPhrases().count >= Constants.amountOfFreeSavedPhrases
        case .voiceCustomization:
            return !isSubscribed()
        }
    }
    
    // Free typed phrases left today, or nil when the user has no limit
    func remainingFreeCustomPhrases() -> Int? {
        guard !isSubscribed() else { return nil }
        
        let lastUsageDate = UserDefaults.standard.object(forKey: AppStorageKeys.lastCustomPhraseDate) as? Date ?? Date.distantPast
        guard Calendar.current.isDateInToday(lastUsageDate) else { return Constants.amountOfFreePhrases }
        
        let usedToday = UserDefaults.standard.integer(forKey: AppStorageKeys.customPhrasesUsedToday)
        return max(0, Constants.amountOfFreePhrases - usedToday)
    }
}
