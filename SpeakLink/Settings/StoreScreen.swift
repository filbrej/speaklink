//
//  StoreScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/24.
//

import SwiftUI

struct StoreScreen: View {
    
    @ObservedObject var store = Store()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack {
                if store.products.isEmpty {
                    ProgressView()
                } else {
                    productsList
                }
            }.task {
                await store.fetchProducts()
            }
            .navigationTitle("Tip Store")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .tint(.secondary)
                    }
                }
            }
        }
    }
    
    var productsList: some View {
        ForEach(store.products, id: \.id) { product in
            HStack(alignment: .center) {
                Text(product.description)
                    .font(.headline)
                
                Spacer()
                
                Button(product.displayPrice) {
                    Task {
                        dismiss()
                        try await store.purchase(product)
                    }
                }
                .buttonStyle(.borderedProminent)
                .font(.title2)
            }
            .padding()
        }
    }
}
