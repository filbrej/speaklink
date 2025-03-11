//
//  PhrasesScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI
import TipKit
import AVKit

struct PhrasesScreen: View {
    
    @Bindable private var volumeManager = VolumeManager()
    private let speechManager = SpeechManager()

    @State private var searchText = ""
    private var phrases: [Phrase] = Phrase.allCases
    
    private var filteredPhrases: [Phrase] {
        let filteredPhrases = phrases.filter { $0.textToSpeak.lowercased().hasPrefix(searchText.lowercased()) }
        return searchText.isEmpty ? phrases : filteredPhrases
    }
    
    private let synthesizer = AVSpeechSynthesizer()

    private var categories: [PhraseCategory] {
        var result = [PhraseCategory]()
        PhraseCategory.allCases.forEach { category in
            if filteredPhrases.contains(where: { $0.category == category }) {
                result.append(category)
            }
        }
        
        if !searchText.isEmpty {
            selectedCategories.removeAll()
            return result
        }
        
        if selectedCategories.isEmpty {
            return result
        } else {
            return selectedCategories
        }
    }
    
    private var allCategories = PhraseCategory.allCases
    @State private var selectedCategories = [PhraseCategory]()
    
    private var columns: [GridItem] {
        let minimumSize: CGFloat = UIDevice.isIPad ? 150 : 100
        return [GridItem(.adaptive(minimum: minimumSize, maximum: 150), spacing: 12)]
    }

    var body: some View {
        NavigationStack {
            Group {
                if filteredPhrases.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    gridContainer
                }
            }
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always)
            )
        }
    }
    
    private var gridContainer: some View {
        VStack(spacing: 0) {
            if searchText.isEmpty {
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
        ForEach(categories, id: \.self) { category in
            VStack(alignment: .leading, spacing: 8) {
                Text(category.title)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(filteredPhrases, id: \.self) { phrase in
                        if category.phrases.contains(phrase) {
                            PhraseButton(phrase: phrase) {
                                speak(phrase: phrase.textToSpeak)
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
                ForEach(allCategories, id: \.self) { category in
                    CategoryPillButton(category: category, selectedCategories: $selectedCategories)
                }
            }
            .padding([.horizontal, .bottom])
        }.scrollIndicators(.hidden)
    }
    
    private func speak(phrase: String) {
        let utterance = AVSpeechUtterance(string: phrase)
        utterance.voice = .init(language: "en-US")
        utterance.rate = Float(speechManager.speechSpeed)

        guard synthesizer.isSpeaking == false else { return }
        synthesizer.speak(utterance)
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
