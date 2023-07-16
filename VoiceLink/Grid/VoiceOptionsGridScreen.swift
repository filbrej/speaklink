//
//  ContentView.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

struct VoiceOptionsGridScreen: View {
    
    @ObservedObject var viewModel = VoiceOptionsGridViewModel()
    
    private let columns = [
        GridItem(.flexible(minimum: 100, maximum: 150)),
        GridItem(.flexible(minimum: 100, maximum: 150)),
        GridItem(.flexible(minimum: 100, maximum: 150))
    ]
    
    var body: some View {
        NavigationView {
            ScrollView {
                ForEach(viewModel.voiceCategories, id: \.self) { category in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(category.title)
                            .font(.headline)
                            .foregroundStyle(.secondary)
                        
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(viewModel.filteredVoiceOptions, id: \.self) { option in
                                if category.options.contains(option) {
                                    Button {
                                        viewModel.send(.speak(option.textToSpeak))
                                    } label: {
                                        VoiceOptionView(option: option)
                                    }
                                }
                            }
                        }
                    }.padding()
                }
            }
            .navigationTitle("VoiceLink")
            .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer(displayMode: .always))
        }
    }
}

private struct VoiceOptionView: View {
    
    var option: VoiceOption
    
    var body: some View {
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

struct VoiceOptionsGridScreen_Previews: PreviewProvider {
    static var previews: some View {
        VoiceOptionsGridScreen().environmentObject(VoiceOptionsGridViewModel())
    }
}
