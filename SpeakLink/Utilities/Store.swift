//
//  Store.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/24.
//

import Foundation
import StoreKit

enum SubscriptionTier: String, CaseIterable {
    case weekly = "com.filipbrej.speaklink.weekly"
    case monthly = "com.filipbrej.speaklink.monthly"
    case yearly = "com.filipbrej.speaklink.yearly"
    case lifetime = "com.filipbrej.speaklink.permanent"
    
    var displayName: String {
        switch self {
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .yearly: return "Yearly"
        case .lifetime: return "Lifetime"
        }
    }
    
    var duration: String {
        switch self {
        case .weekly: return "per week"
        case .monthly: return "per month"
        case .yearly: return "per year"
        case .lifetime: return "Lifetime Access"
        }
    }
}

enum PremiumFeature {
    case unlimitedCustomPhrases
    case drawingTools
    case favorites
    
    var iconName: String {
        switch self {
        case .unlimitedCustomPhrases:
            "text.bubble.fill"
        case .drawingTools:
            "paintbrush.fill"
        case .favorites:
            "star.fill"
        }
    }
    
    var description: String {
        switch self {
        case .unlimitedCustomPhrases:
            return "Free accounts are limited to \(Constants.amountOfFreePhrases) custom phrases per day. Upgrade to Premium for unlimited custom phrases."
        case .drawingTools:
            return "Access a complete suite of drawing tools with more colors, brush styles, and precision controls."
        case .favorites:
            return "Add phrases to your favorites for quick access anytime."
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
                    await processTransaction(transaction)
                    activeTransactions.insert(transaction)
                    await transaction.finish()
                }
            }
        }
        
        Task {
            await fetchProducts()
            await fetchActiveTransactions()
            await updateSubscriptionStatus()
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
                await processTransaction(transaction)
                activeTransactions.insert(transaction)
                await transaction.finish()
            }
        case .userCancelled, .pending:
            break
        @unknown default:
            break
        }
    }
    
    private func processTransaction(_ transaction: Transaction) async {
        await updateSubscriptionStatus()
    }
    
    func updateSubscriptionStatus() async {
        var latestExpirationDate: Date?
        var currentTier: SubscriptionTier?
        
        for transaction in activeTransactions {
            guard transaction.revocationDate == nil else { continue }
            
            guard transaction.productID != SubscriptionTier.lifetime.rawValue else {
                hasLifetimeAccess = true
                return
            }
            
            // Skip lifetime purchase when checking subscriptions
            guard transaction.productID != SubscriptionTier.lifetime.rawValue else { continue }
            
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
    }
    
    func isSubscribed() -> Bool {
        if hasLifetimeAccess { return true }
        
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
            
            // Free users get 5 custom phrases per day
            return usedToday >= Constants.amountOfFreePhrases
        case .drawingTools:
            return !isSubscribed()
        case .favorites:
            return !isSubscribed()
        }
    }
}
