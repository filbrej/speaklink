//
//  TipsPurchaseSheet.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/5/24.
//

import SwiftUI

struct TipsPurchaseView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack {
                VStack {
                    Text("Hello")
                    Text("Hello")
                    Text("Hello")
                    Text("Hello")
                    Spacer()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button  {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }.foregroundStyle(.mint.gradient)
                }
            }
            .navigationTitle("Tip Store")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    TipsPurchaseSheet()
}
