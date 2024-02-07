//
//  PhrasesScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI
import TipKit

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
            Group {
                if viewModel.filteredPhrases.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                } else {
                    gridContainer
                }
            }
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always)
            )
        }
    }
    
    private var gridContainer: some View {
        VStack(spacing: 0) {
            if viewModel.searchText.isEmpty {
                gridHeader
            }
            ScrollView {
                TipView(PhraseButtonTip()).padding()
                gridView
            }
        }
        .navigationTitle("Phrases")
        .navigationBarTitleDisplayMode(.inline)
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
    }
    
    private var gridView: some View {
        ForEach(viewModel.categories, id: \.self) { category in
            VStack(alignment: .leading, spacing: 8) {
                Text(category.title)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(viewModel.filteredPhrases, id: \.self) { phrase in
                        if category.phrases.contains(phrase) {
                            PhraseButton(phrase: phrase) {
                                viewModel.send(.speak(phrase.textToSpeak))
                            }
                        }
                    }
                }
            }.padding()
        }
    }
    
    private var gridHeader: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 16) {
                ForEach(viewModel.allCategories, id: \.self) { category in
                    CategoryPillButton(category: category, selectedCategories: $viewModel.selectedCategories)
                }
            }
            .padding([.horizontal, .bottom])
        }.scrollIndicators(.hidden)
    }
}

private struct PhraseButton: View {
    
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
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.leading)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    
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

private struct CategoryPillButton: View {
    let category: PhraseCategory
    @Binding var selectedCategories: [PhraseCategory]
    @State private var isSelected = false // Used for haptics only
    
    var body: some View {
        Button {
            withAnimation(.spring(duration: 0.3)) {
                if selectedCategories.contains(category) {
                    if let index = selectedCategories.firstIndex(where: { $0 == category }) {
                        selectedCategories.remove(at: index)
                    }
                } else {
                    selectedCategories.append(category)
                }
                isSelected.toggle()
            }
        } label: {
            HStack {
                if selectedCategories.contains(category) {
                    Image(systemName: "checkmark")
                        .transition(.opacity)
                }
                Text(category.title)
                    .font(.title2)
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(category.cardColor.gradient.opacity(0.8))
            .clipShape(.capsule)
        }.sensoryFeedback(.selection, trigger: isSelected)
    }
}

#Preview {
    PhrasesScreen()
}
