//
//  Store.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/24.
//

import Foundation
import StoreKit

@MainActor
final class Store: ObservableObject {
    
    private var productIds = [
        "com.speaklink.smalltip2",
        "com.speaklink.mediumtip2",
        "com.speaklink.largetip2",
        "com.speaklink.ultratip2"
    ]
    
    @Published private(set) var products: [Product] = []
    @Published private(set) var activeTransactions = Set<StoreKit.Transaction>()
        
    private var updates: Task<Void, Never>?

    init() { 
        updates = Task {
            for await update in StoreKit.Transaction.updates {
                if let transaction = try? update.payloadValue {
                    activeTransactions.insert(transaction)
                    await transaction.finish()
                }
            }
        }
    }
    
    deinit {
        updates?.cancel()
    }
    
    func fetchActiveTransactions() async {
        var activeTransactions: Set<StoreKit.Transaction> = []
        
        for await entitlement in StoreKit.Transaction.currentEntitlements {
            if let transaction = try? entitlement.payloadValue {
                activeTransactions.insert(transaction)
            }
        }
        
        self.activeTransactions = activeTransactions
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
                activeTransactions.insert(transaction)
                await transaction.finish()
            }
        case .userCancelled:
            break
        case .pending:
            break
        @unknown default:
            break
        }
    }
}
