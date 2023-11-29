//
//  TipStore.swift
//  VoiceLink
//
//  Created by Filip Brej on 11/28/23.
//

import Foundation
import StoreKit

enum PurchaseError: LocalizedError {
    case failedVerification
    case system(Error)
    
    var errorDescription: String? {
        switch self {
        case .failedVerification:
            return "User transaction verification failed."
        case .system(let error):
            return error.localizedDescription
        }
    }
}

enum PurchaseAction: Equatable {
    case success
    case failure(PurchaseError)
    
    static func == (lhs: PurchaseAction, rhs: PurchaseAction) -> Bool {
        switch (lhs, rhs) {
        case (.success, .success): return true
        case (let .failure(lhsError), let .failure(rhsError)):
            return lhsError.localizedDescription == rhsError.localizedDescription
        default: return false
        }
    }
}

@MainActor
final class TipStore: ObservableObject {
    
    typealias PurchaseResult = Product.PurchaseResult
    typealias TransactionListener = Task<Void, Error>
    
    @Published private(set) var items = [Product]()
    @Published private(set) var action: PurchaseAction? {
        didSet {
            switch action {
            case .failure:
                hasError = true
            default:
                hasError = false
            }
        }
    }
    
    @Published var hasError = false
    
    var error: PurchaseError? {
        switch action {
        case .failure(let purchaseError):
            return purchaseError
        default:
            return nil
        }
    }
    
    private var transactionListener: TransactionListener?
    
    private let productIdentifiers =
    [
        "com.tinytip.id",
        "com.smalltip.id",
        "com.mediumtip.id",
        "com.largetip.id"
    ]
    
    init() {
        
        transactionListener = configureTransactionListener()
        Task { [weak self] in
            await self?.retrieveProducts()
        }
    }
    
    deinit {
        transactionListener?.cancel()
    }
    
    func purchase(_ item: Product) async {
        do {
            let result = try await item.purchase()
            try await handlePurchase(from: result)
            action = .success
        } catch {
            action = .failure(.system(error))
        }
    }
    
    func reset() {
        action = nil
    }
    
    private func handlePurchase(from result: PurchaseResult) async throws {
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
        case .userCancelled:
            print("")
        case .pending:      
            print("")
         default:
            break
        }
    }
    
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw PurchaseError.failedVerification
        case .verified(let signedType):
            return signedType
        }
    }
    
    func configureTransactionListener() -> TransactionListener {
        Task.detached(priority: .background) { @MainActor [weak self] in
            do {
                for await result in Transaction.updates {
                    let transaction = try self?.checkVerified(result)
                    self?.action = .success
                    await transaction?.finish()
                }
            } catch {
                self?.action = .failure(.system(error))
            }
        }
    }
    
    private func retrieveProducts() async {
        do {
            // Products sorted from lowest price to highest price
            let products = try await Product.products(for: productIdentifiers).sorted { $0.price < $1.price }
            items = products
        } catch {
            action = .failure(.system(error))
        }
    }
}
