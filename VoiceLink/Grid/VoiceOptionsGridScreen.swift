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
                    ForEach(viewModel.voiceOptions, id: \.self) { option in
                        VoiceOptionView(option: option)
                    }
                }
            }
            .navigationTitle("VoiceLink")
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        VoiceOptionsGridScreen().environmentObject(VoiceOptionsGridViewModel())
    }
}

private struct VoiceOptionView: View {
    
    var option: VoiceOptionsGridViewModel.VoiceOption
    
    var body: some View {
        VStack(alignment: .leading) {
            Spacer()
            
            HStack {
                Text(option.displayText)
                Spacer()
            }.padding(4)
        }
        .foregroundColor(Color.white)
        .frame(width: 110, height: 110)
        .background(Color.blue.gradient)
        .cornerRadius(8)
    }
}
