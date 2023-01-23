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
        GridItem(.fixed(100)),
        GridItem(.fixed(100)),
        GridItem(.fixed(100))
    ]
    
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns) {
                ForEach(viewModel.voiceOptions, id: \.self) { option in
                    VoiceOptionView(option: option)
                }
            }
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
                Text("Air Conditioning")
                Spacer()
            }.padding(4)
        }
        .foregroundColor(Color.white)
        .frame(width: 100, height: 100)
        .background(Color.blue.gradient)
        .cornerRadius(8)
    }
}
