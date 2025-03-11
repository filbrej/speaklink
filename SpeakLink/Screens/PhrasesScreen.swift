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
    @State private var speakingPhrase: Phrase?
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
        
        if selectedCategories.isEmpty {
            return result
        } else {
            return selectedCategories
        }
    }
    
    private var allCategories = PhraseCategory.allCases
    @State private var selectedCategories = [PhraseCategory]()
    
    private var columns: [GridItem] {
        let minimumSize: CGFloat = UIDevice.isIPad ? 180 : 150
        return [GridItem(.adaptive(minimum: minimumSize, maximum: 200), spacing: 16)]
    }

    @GestureState private var isScrolling = false

    var body: some View {
        NavigationStack {
            Group {
                if filteredPhrases.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    gridContainer
                        .padding(.bottom, 100) // account for the floating tab bar

                }
            }
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search phrases..."
            )
            .onChange(of: searchText) { oldValue, newValue in
                if !newValue.isEmpty {
                    selectedCategories.removeAll()
                }
            }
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
            VStack(alignment: .leading, spacing: 12) {
                Text(category.title)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                    .padding(.horizontal)
                
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(filteredPhrases, id: \.self) { phrase in
                        if category.phrases.contains(phrase) {
                            PhraseButton(
                                phrase: phrase,
                                isCurrentlySpeaking: speakingPhrase == phrase
                            ) {
                                speak(phrase: phrase)
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
    }
    
    private var gridHeader: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(allCategories, id: \.self) { category in
                    CategoryPillButton(
                        category: category, 
                        selectedCategories: $selectedCategories,
                        isDisabled: isScrolling
                    )
                }
            }
            .padding([.horizontal, .bottom])
        }
        .simultaneousGesture(
            DragGesture()
                .updating($isScrolling) { _, state, _ in
                    state = true
                }
        )
    }
    
    private func speak(phrase: Phrase) {
        let utterance = AVSpeechUtterance(string: phrase.textToSpeak)
        utterance.voice = .init(language: "en-US")
        utterance.rate = Float(speechManager.speechSpeed)

        guard synthesizer.isSpeaking == false else { return }
        withAnimation(.spring(duration: 0.3)) {
            speakingPhrase = phrase
        }
        synthesizer.speak(utterance)
        
        // Reset speaking state after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(duration: 0.3)) {
                if speakingPhrase == phrase {
                    speakingPhrase = nil
                }
            }
        }
    }
}

private struct PhraseButton: View {
    let phrase: Phrase
    let isCurrentlySpeaking: Bool
    let action: () -> ()
    
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        Button {
            action()
        } label: {
            VStack(alignment: .leading) {
                Spacer()
                
                HStack {
                    Text(phrase.displayText)
                        .font(.title3)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.leading)
                        .minimumScaleFactor(0.8)
                    
                    Spacer()
                    
                    Image(systemName: "waveform")
                        .font(.title3)
                        .opacity(isCurrentlySpeaking ? 1 : 0.7)
                        .scaleEffect(isCurrentlySpeaking ? 1.2 : 1)
                }.padding([.bottom, .horizontal], 12)
            }
            .foregroundColor(Color.white)
            .frame(height: 130)
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(phrase.category.cardColor.gradient)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(colorScheme == .dark ? .white.opacity(0.1) : .black.opacity(0.1))
            }
            .shadow(color: phrase.category.cardColor.opacity(0.3), radius: 8, y: 4)
        }
    }
}

private struct CategoryPillButton: View {
    let category: PhraseCategory
    @Binding var selectedCategories: [PhraseCategory]
    let isDisabled: Bool
    @State private var isSelected = false
    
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
            HStack(spacing: 6) {
                if selectedCategories.contains(category) {
                    Image(systemName: "checkmark")
                        .transition(.opacity)
                        .fontWeight(.semibold)
                }
                Text(category.title)
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background {
                Capsule(style: .continuous)
                    .fill(category.cardColor.gradient.opacity(0.8))
            }
            .overlay {
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.2))
            }
        }
        .disabled(isDisabled)
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}

#Preview {
    PhrasesScreen()
}
