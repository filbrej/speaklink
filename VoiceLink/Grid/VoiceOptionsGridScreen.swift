//
//  ContentView.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

struct VoiceOptionsGridScreen: View {
    
    @EnvironmentObject var viewModel: VoiceOptionsGridViewModel
    
    private let columns = [
        GridItem(.fixed(110)),
        GridItem(.fixed(110)),
        GridItem(.fixed(110))
    ]
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: columns) {
                    ForEach(viewModel.filteredVoiceOptions, id: \.self) { option in
                        Button {
                            viewModel.send(.speak(option.textToSpeak))
                        } label: {
                            VoiceOptionView(option: option)
                        }
                    }
                }
            }
            .navigationTitle("VoiceLink")
            .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer(displayMode: .always))
        }
    }
}

struct VoiceOptionsGridScreen_Previews: PreviewProvider {
    static var previews: some View {
        VoiceOptionsGridScreen().environmentObject(VoiceOptionsGridViewModel())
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
        .background(Color.blue.gradient)
        .cornerRadius(8)
    }
}
