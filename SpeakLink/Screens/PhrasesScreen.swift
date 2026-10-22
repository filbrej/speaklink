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
    private let speechManager = SpeechManager()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @EnvironmentObject private var store: Store
    
    @State private var searchText = ""
    @State private var speakingPhrase: Phrase?
    @State private var favoritePhrases = Set<Phrase>()
    @State private var showSubscriptionOverlay = false
    private var phrases: [Phrase] = Phrase.allCases
    
    private var filteredPhrases: [Phrase] {
        var result = phrases
        
        // Apply search filter if there's search text
        if !searchText.isEmpty {
            result = result.filter { $0.textToSpeak.localizedStandardContains(searchText) }
        }
        
        // Filter by favorites if favorites filter is active
        if showingFavoritesOnly {
            result = result.filter { favoritePhrases.contains($0) }
        }
        
        return result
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
    @State private var showingFavoritesOnly = false
    
    private var columns: [GridItem] {
        let minimumSize: CGFloat = dynamicTypeSize >= .xxLarge ? 
            (horizontalSizeClass == .regular ? 230 : 200) :
            (horizontalSizeClass == .regular ? 180 : 150)
        return [GridItem(.adaptive(minimum: minimumSize, maximum: dynamicTypeSize >= .xxLarge ? 250 : 200), spacing: dynamicPadding)]
    }

    @GestureState private var isScrolling = false
    
    private var dynamicPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 16
        case .large, .xLarge:
            return 20
        case .xxLarge, .xxxLarge:
            return 24
        default:
            return 28
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if filteredPhrases.isEmpty {
                    emptyState
                } else {
                    gridContainer
                }
            }
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "What would you like to say?"
            )
            .onChange(of: searchText) { _, newValue in
                if !newValue.isEmpty {
                    selectedCategories.removeAll()
                }
            }
            .premiumFeatureOverlay(
                for: .favorites,
                isPresented: $showSubscriptionOverlay
            ) {
                showSubscriptionOverlay = false
            }
        }
        .onAppear {
            // Load saved favorites when view appears
            favoritePhrases = UserDefaults.standard.loadFavoritePhrases()
        }
    }
    
    private var gridContainer: some View {
        VStack(spacing: 0) {
            if searchText.isEmpty {
                gridHeader
            }
            ScrollView {
                    TipView(PhraseButtonTip()).padding(dynamicPadding)
                    gridView
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("Quick Speak")
        .navigationBarTitleDisplayMode(.large)
    }
    
    private var emptyState: some View {
        ContentUnavailableView {
            Label(
                showingFavoritesOnly ? "No Favorites Yet" : "No Phrases Found",
                systemImage: showingFavoritesOnly ? "star" : "magnifyingglass"
            )
        } description: {
            Text(
                showingFavoritesOnly
                    ? "Tap the star on a phrase to keep it handy here."
                    : "Try a different search or clear your category filters."
            )
        } actions: {
            Button("Show All Phrases") {
                searchText = ""
                selectedCategories.removeAll()
                showingFavoritesOnly = false
            }
            .buttonStyle(.borderedProminent)
            .tint(.mint)
        }
        .navigationTitle("Quick Speak")
        .navigationBarTitleDisplayMode(.large)
    }
    
    private var gridView: some View {
        ForEach(categories, id: \.self) { category in
            VStack(alignment: .leading, spacing: dynamicPadding * 0.75) {
                Text(category.title)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                    .padding(.horizontal, dynamicPadding)
                    .accessibilityAddTraits(.isHeader)
                
                LazyVGrid(columns: columns, spacing: dynamicPadding) {
                    ForEach(filteredPhrases, id: \.self) { phrase in
                        if category.phrases.contains(phrase) {
                            PhraseButton(
                                phrase: phrase,
                                isCurrentlySpeaking: speakingPhrase == phrase,
                                isFavorite: favoritePhrases.contains(phrase),
                                dynamicTypeSize: dynamicTypeSize,
                                speakAction: {
                                    speak(phrase: phrase)
                                },
                                favoriteAction: {
                                    toggleFavorite(phrase: phrase)
                                }
                            )
                        }
                    }
                }
                .padding(.horizontal, dynamicPadding)
            }
            .padding(.vertical, dynamicPadding)
        }
    }
    
    private var gridHeader: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: dynamicPadding * 0.75) {
                // Favorites pill button
                FavoritesPillButton(
                    showingFavoritesOnly: $showingFavoritesOnly,
                    favoritePhrases: favoritePhrases,
                    isDisabled: isScrolling,
                    dynamicTypeSize: dynamicTypeSize,
                    onToggle: {
                        // Clear category filters when toggling to favorites
                        if showingFavoritesOnly {
                            selectedCategories.removeAll()
                        }
                    }
                )
                
                ForEach(allCategories, id: \.self) { category in
                    CategoryPillButton(
                        category: category, 
                        selectedCategories: $selectedCategories,
                        showingFavoritesOnly: $showingFavoritesOnly,
                        isDisabled: isScrolling || showingFavoritesOnly,
                        dynamicTypeSize: dynamicTypeSize
                    )
                }
            }
            .padding([.horizontal, .bottom], dynamicPadding)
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
        Task {
            try? await Task.sleep(for: .seconds(0.5))
            await MainActor.run {
                withAnimation {
                    if speakingPhrase == phrase {
                        speakingPhrase = nil
                    }
                }
            }
        }
    }
    
    private func toggleFavorite(phrase: Phrase) {
        if store.isFeatureLocked(.favorites) {
            showSubscriptionOverlay = true
            return
        }
        
        withAnimation(.spring(duration: 0.3)) {
            if favoritePhrases.contains(phrase) {
                favoritePhrases.remove(phrase)
                
                // If we just removed the last favorite and favorites filter is on, turn it off
                if favoritePhrases.isEmpty && showingFavoritesOnly {
                    showingFavoritesOnly = false
                }
            } else {
                favoritePhrases.insert(phrase)
            }
            
            // Save favorites to UserDefaults whenever they change
            UserDefaults.standard.saveFavoritePhrases(favoritePhrases)
        }
    }
}

private struct PhraseButton: View {
    let phrase: Phrase
    let isCurrentlySpeaking: Bool
    let isFavorite: Bool
    let dynamicTypeSize: DynamicTypeSize
    let speakAction: () -> Void
    let favoriteAction: () -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    
    private var buttonHeight: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 130
        case .large, .xLarge:
            return 150
        case .xxLarge:
            return 170
        default:
            return 190
        }
    }
    
    private var iconPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium, .large:
            return 12
        case .xLarge, .xxLarge:
            return 16
        default:
            return 20
        }
    }
    
    var body: some View {
            Button {
                speakAction()
            } label: {
                VStack(alignment: .leading) {
                    HStack {
                        Spacer()
                        Button {
                            favoriteAction()
                        } label: {
                            Image(systemName: isFavorite ? "star.fill" : "star")
                                .font(.title3)
                                .foregroundColor(.white)
                                .padding(8)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
                    }
                    .padding(.top, iconPadding)
                    .padding(.trailing, iconPadding * 0.5)
                    
                    Spacer()
                    
                    HStack(alignment: .center) {
                        Text(phrase.displayText)
                            .font(.title3)
                            .fontWeight(.semibold)
                            .multilineTextAlignment(.leading)
                            .minimumScaleFactor(0.7)
                            .lineLimit(dynamicTypeSize >= .xxLarge ? 4 : 3)
                        
                        Spacer()
                        
                        Image(systemName: "waveform")
                            .font(.title3)
                            .opacity(isCurrentlySpeaking ? 1 : 0.7)
                            .scaleEffect(isCurrentlySpeaking ? 1.2 : 1)
                            .symbolEffect(
                                .variableColor.iterative,
                                options: .repeating,
                                isActive: isCurrentlySpeaking
                            )
                            .accessibilityHidden(true)
                    }.padding([.bottom, .horizontal], iconPadding)
                }
                .foregroundColor(Color.white)
                .frame(height: buttonHeight)
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(phrase.category.cardColor.gradient)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(colorScheme == .dark ? .white.opacity(0.15) : .black.opacity(0.05), lineWidth: 1)
                }
                .shadow(color: phrase.category.cardColor.opacity(0.3), radius: 10, y: 5)
            }
            .scaleEffect(isCurrentlySpeaking ? 1.02 : 1.0)
            .animation(.spring(response: 0.3), value: isCurrentlySpeaking)
            .accessibilityLabel(phrase.displayText)
            .accessibilityHint("Tap to speak this phrase")
            .accessibilityAddTraits(isCurrentlySpeaking ? .isSelected : [])
    }
}

private struct FavoritesPillButton: View {
    @Binding var showingFavoritesOnly: Bool
    let favoritePhrases: Set<Phrase>
    let isDisabled: Bool
    let dynamicTypeSize: DynamicTypeSize
    let onToggle: () -> Void
    
    private var pillPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 8
        case .large, .xLarge:
            return 10
        case .xxLarge, .xxxLarge:
            return 12
        default:
            return 14
        }
    }
    
    private var horizontalPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 16
        case .large, .xLarge:
            return 18
        case .xxLarge, .xxxLarge:
            return 20
        default:
            return 22
        }
    }
    
    var body: some View {
        Button {
            withAnimation(.spring(duration: 0.3)) {
                showingFavoritesOnly.toggle()
                onToggle()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: showingFavoritesOnly ? "star.fill" : "star")
                    .fontWeight(.semibold)
                    .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                
                Text("Favorites")
                    .font(dynamicTypeSize >= .xxLarge ? .title2 : .title3)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, pillPadding)
            .background {
                Capsule(style: .continuous)
                    .fill(Color.yellow.gradient.opacity(showingFavoritesOnly ? 1 : 0.8))
            }
            .overlay {
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.2))
            }
        }
        .disabled(isDisabled || (favoritePhrases.isEmpty && !showingFavoritesOnly))
        .opacity(favoritePhrases.isEmpty ? 0.5 : 1)
        .animation(.spring(response: 0.3), value: showingFavoritesOnly)
        .sensoryFeedback(.selection, trigger: showingFavoritesOnly)
        .accessibilityLabel("Favorites filter")
        .accessibilityValue(showingFavoritesOnly ? "Selected" : "Not selected")
        .accessibilityHint(favoritePhrases.isEmpty ? "No favorite phrases" : "Tap to \(showingFavoritesOnly ? "show all phrases" : "show only favorite phrases")")
    }
}

private struct CategoryPillButton: View {
    let category: PhraseCategory
    @Binding var selectedCategories: [PhraseCategory]
    @Binding var showingFavoritesOnly: Bool
    let isDisabled: Bool
    let dynamicTypeSize: DynamicTypeSize
    @State private var isSelected = false
    
    private var pillPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 8
        case .large, .xLarge:
            return 10
        case .xxLarge, .xxxLarge:
            return 12
        default:
            return 14
        }
    }
    
    private var horizontalPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 16
        case .large, .xLarge:
            return 18
        case .xxLarge, .xxxLarge:
            return 20
        default:
            return 22
        }
    }
    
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
                        .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                }
                Text(category.title)
                    .font(dynamicTypeSize >= .xxLarge ? .title2 : .title3)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, pillPadding)
            .background {
                Capsule(style: .continuous)
                    .fill(category.cardColor.gradient.opacity(0.8))
            }
            .overlay {
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.2))
            }
        }
        .animation(.spring(response: 0.3), value: selectedCategories.contains(category))
        .disabled(isDisabled || showingFavoritesOnly)
        .opacity(showingFavoritesOnly ? 0.5 : 1)
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityLabel("\(category.title) category")
        .accessibilityValue(selectedCategories.contains(category) ? "Selected" : "Not selected")
        .accessibilityHint("Tap to \(selectedCategories.contains(category) ? "deselect" : "select") this category")
    }
}

#Preview {
    PhrasesScreen()
        .environmentObject(Store())
}
