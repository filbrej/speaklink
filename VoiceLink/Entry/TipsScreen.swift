//
//  TipsScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 11/28/23.
//

import SwiftUI
import StoreKit

struct TipsScreen: View {
    
    @EnvironmentObject var store: TipStore
    var body: some View {
        VStack {
            ForEach(store.items, id: \.self) { item in
                TipItemView(item: item)
            }
        }
    }
}

private struct TipItemView: View {
    let item: Product
    @EnvironmentObject private var store: TipStore

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.displayName)
                Text(item.description)

            }
            Spacer()
            Button(item.displayPrice) {
                Task { await store.purchase(item) }
            }.buttonStyle(.bordered)
        }.onChange(of: store.action) { oldValue, newValue in
            switch newValue {
            case .success: store.reset()
            case .failure: store.reset()
            default: store.reset()
            }
        }
        .alert("Something went wrong", isPresented: $store.hasError, presenting: store.error) { _ in }
    }
}

#Preview {
    TipsScreen()
}
