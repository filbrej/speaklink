//
//  VoiceOptionsScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

struct VoiceOptionsScreen: View {
    
    @ObservedObject var viewModel = VoiceOptionsViewModel()
    
    private let columns = [
        GridItem(.flexible(minimum: 100, maximum: 150)),
        GridItem(.flexible(minimum: 100, maximum: 150)),
        GridItem(.flexible(minimum: 100, maximum: 150))
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                if viewModel.filteredVoiceOptions.isEmpty {
                    ContentUnavailableView(
                        "No phrases found",
                        systemImage: "bubble.left.and.exclamationmark.bubble.right",
                        description: Text("We could not find a phrase from your search. Please try again.")
                    )
                } else {
                    ForEach(viewModel.voiceCategories, id: \.self) { category in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(category.title)
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(viewModel.filteredVoiceOptions, id: \.self) { option in
                                    if category.options.contains(option) {
                                        VoiceOptionView(option: option) {
                                            viewModel.send(.speak(option.textToSpeak))
                                        }
                                    }
                                }
                            }
                        }.padding()
                    }
                }
            }
            .navigationTitle("VoiceLink")
            .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer(displayMode: .always))
        }
    }
}

private struct VoiceOptionView: View {
    
    let option: VoiceOption
    let action: () -> ()
    
    var body: some View {
        
        Button {
            action()
        } label: {
            VStack(alignment: .leading) {
                Spacer()
                
                HStack {
                    Text(option.displayText)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                }.padding([.bottom, .leading], 8)
            }
            .foregroundColor(Color.white)
            .frame(width: 110, height: 110)
            .background(option.category.cardColor.gradient)
            .cornerRadius(8)
        }
    }
}

struct VoiceOptionsScreen_Previews: PreviewProvider {
    static var previews: some View {
        VoiceOptionsScreen().environmentObject(VoiceOptionsViewModel())
    }
}
