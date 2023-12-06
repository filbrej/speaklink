//
//  PhrasesScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

struct PhrasesScreen: View {
    
    @Bindable private var viewModel = PhrasesViewModel()
    @Bindable private var volumeManager = VolumeManager()
    
    private let columns = [
        GridItem(.flexible(minimum: 100, maximum: 150)),
        GridItem(.flexible(minimum: 100, maximum: 150)),
        GridItem(.flexible(minimum: 100, maximum: 150))
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                if viewModel.filteredPhrases.isEmpty {
                    emptyView
                } else {
                    gridView
                }
            }
            .onAppear {
                volumeManager.checkDeviceVolume()
            }
            .alert("Check your device's volume level.",
                   isPresented: $volumeManager.shouldPresentLowVolumeAlert,
                   actions: {
                Button("OK") { }
            },
                   message: {
                Text("Your device's volume is a little low, which might make it hard for others to hear what you want to say. Use the volume buttons it adjust it.")
            })
            .navigationTitle("Phrases")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always)
            )
        }
    }
    
    var emptyView: some View {
        ContentUnavailableView(
            "No phrases found",
            systemImage: "bubble.left.and.exclamationmark.bubble.right",
            description: Text("We could not find a phrase from your search. Please try again.")
        )
    }
    
    var gridView: some View {
        ForEach(viewModel.categories, id: \.self) { category in
            VStack(alignment: .leading, spacing: 8) {
                Text(category.title)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(viewModel.filteredPhrases, id: \.self) { phrase in
                        if category.phrases.contains(phrase) {
                            PhraseView(phrase: phrase) {
                                viewModel.send(.speak(phrase.textToSpeak))
                            }
                        }
                    }
                }
            }.padding()
        }
    }
}

private struct PhraseView: View {
    
    let phrase: Phrase
    let action: () -> ()
    
    var body: some View {
        
        Button {
            action()
        } label: {
            VStack(alignment: .leading) {
                Spacer()
                
                HStack {
                    Text(phrase.displayText)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                }.padding([.bottom, .leading], 8)
            }
            .foregroundColor(Color.white)
            .frame(width: 110, height: 110)
            .background(phrase.category.cardColor.gradient)
            .cornerRadius(8)
        }
    }
}

#Preview {
    PhrasesScreen()
}
