//
//  PhrasesScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

struct PhrasesScreen: View {
    
    @ObservedObject var viewModel = PhrasesViewModel()
    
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
            .navigationTitle("VoiceLink")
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

struct PhrasesScreen_Previews: PreviewProvider {
    static var previews: some View {
        PhrasesScreen().environmentObject(PhrasesViewModel())
    }
}
