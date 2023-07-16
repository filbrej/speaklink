//
//  VoiceOptionsGridViewModel.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import AVKit
import SwiftUI

final class VoiceOptionsGridViewModel: ObservableObject {
    
    @Published var searchText = ""
    var voiceOptions: [VoiceOption] { VoiceOption.allCases }
    var voiceCategories: [VoiceOptionCategory] { VoiceOptionCategory.allCases }
    
    var filteredVoiceOptions: [VoiceOption] {
        let filteredOptions = voiceOptions.filter { $0.textToSpeak.lowercased().hasPrefix(searchText.lowercased()) }
        return searchText.isEmpty ? voiceOptions : filteredOptions
    }
    
    enum Action {
        case speak(String)
    }
    
    func send(_ action: Action) {
        switch action {
        case .speak(let text):
            speakTextOption(using: text)
        }
    }
    
    private func speakTextOption(using text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = .init(language: "en-US")
        
        let synthesizer = AVSpeechSynthesizer()
        synthesizer.speak(utterance)
    }
}
