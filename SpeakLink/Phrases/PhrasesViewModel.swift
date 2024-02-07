//
//  PhrasesViewModel.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/23.
//

import AVKit
import SwiftUI

@Observable
final class PhrasesViewModel: ObservableObject {
    
    var searchText = ""
    var phrases: [Phrase] = Phrase.allCases
    private let synthesizer = AVSpeechSynthesizer()
    
    private let speechManager = SpeechManager()

    var categories: [PhraseCategory] {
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
    
    var allCategories = PhraseCategory.allCases
    var selectedCategories = [PhraseCategory]()
    
    var filteredPhrases: [Phrase] {
        let filteredPhrases = phrases.filter { $0.textToSpeak.lowercased().hasPrefix(searchText.lowercased()) }
        return searchText.isEmpty ? phrases : filteredPhrases
    }
    
    enum Action {
        case speak(String)
    }
    
    func send(_ action: Action) {
        switch action {
        case .speak(let phrase):
            speak(phrase: phrase)
        }
    }
    
    private func speak(phrase: String) {
        let utterance = AVSpeechUtterance(string: phrase)
        utterance.voice = .init(language: "en-US")
        utterance.rate = Float(speechManager.speechSpeed)

        guard synthesizer.isSpeaking == false else { return }
        synthesizer.speak(utterance)
    }
}
