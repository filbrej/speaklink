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

enum VoiceOption: CaseIterable {
    
    // Greetings
    case hello
    case goodbye
    case goodMorning
    case goodNight
    case goodAfternoon
    case goodDay
    
    // Feeling
    case happy
    case mad
    case sad
    case upset
    case funny
    case tired
    case excited
    case confused
    case full
    case loveYou
    case hurt
    case pain
    case sick
    
    // Request
    case bathroom
    case medicine
    case nurse
    case doctor
    case slower
    case faster
    case thirsty
    case hungry
    case inclineBed
    case declineBed
    case layDown
    case standUp
    case sitUp
    case sitDown
    case more
    case less
    case tissue
    case go
    case hear
    case helpMe
    case lightOn
    case lightOff
    case dimLight
    case brighter
    case darker
    case openWindow
    case closeWindow
    case openShades
    case closeShades
    case airConditioning
    case heat
    case sayAgain
    case stop
    
    // Question
    case who
    case what
    case when
    case `where`
    case why
    case how
    case really
    
    // Response
    case yes
    case no
    case thankYou
    case okay
    case dontKnow
    case good
    case bad
    case better
    case worse
    case tooFast
    case tooSlow
    case cooler
    case warmer
    case tooCold
    case tooWarm
    case justRight
    case awake
    case finished
    
    var category: VoiceOptionCategory {
        switch self {
        case .hello,
                .goodbye,
                .goodMorning,
                .goodNight,
                .goodAfternoon,
                .goodDay: return .greeting
        case .happy,
                .mad,
                .sad,
                .upset,
                .funny,
                .tired,
                .excited,
                .confused,
                .full,
                .loveYou,
                .hurt,
                .pain,
                .sick: return .feeling
        case .bathroom,
                .medicine,
                .nurse,
                .doctor,
                .slower,
                .faster,
                .thirsty,
                .hungry,
                .inclineBed,
                .declineBed,
                .layDown,
                .standUp,
                .sitUp,
                .sitDown,
                .more,
                .less,
                .tissue,
                .go,
                .hear,
                .helpMe,
                .lightOn,
                .lightOff,
                .dimLight,
                .brighter,
                .darker,
                .openWindow,
                .closeWindow,
                .openShades,
                .closeShades,
                .airConditioning,
                .heat,
                .sayAgain,
                .stop: return .request
            case .who,
                .what,
                .when,
                .where,
                .why,
                .how,
                .really: return .question
            
            case .yes,
                .no,
                .thankYou,
                .okay,
                .dontKnow,
                .good,
                .bad,
                .better,
                .worse,
                .tooFast,
                .tooSlow,
                .cooler,
                .warmer,
                .tooCold,
                .tooWarm,
                .justRight,
                .awake,
                .finished: return .response
        }
    }
    
    var displayText: String {
        switch self {
        case .hello: return "Hello"
        case .goodbye: return "Good bye"
        case .goodMorning: return "Good morning"
        case .goodNight: return "Good night"
        case .goodAfternoon: return "Good afternoon"
        case .goodDay: return "Good day"
        case .happy: return "Happy"
        case .mad: return "Mad"
        case .sad: return "Sad"
        case .upset: return "Upset"
        case .funny: return "Funny"
        case .tired: return "Tired"
        case .excited: return "Excited"
        case .confused: return "Confused"
        case .full: return "Full"
        case .loveYou: return "I love you"
        case .hurt: return "Hurt"
        case .pain: return "Pain"
        case .sick: return "Sick"
        case .bathroom: return "Bathroom"
        case .medicine: return "Medicine"
        case .nurse: return "Nurse"
        case .doctor: return "Doctor"
        case .slower: return "Slower"
        case .faster: return "Faster"
        case .thirsty: return "Thirsty"
        case .hungry: return "Hungry"
        case .inclineBed: return "Incline bed"
        case .declineBed: return "Decline bed"
        case .layDown: return "Lay down"
        case .standUp: return "Stand up"
        case .sitUp: return "Sit up"
        case .sitDown: return "Sit down"
        case .more: return "More"
        case .less: return "Less"
        case .tissue: return "Tissue"
        case .go: return "Go"
        case .hear: return "Hear"
        case .helpMe: return "Help"
        case .lightOn: return "Light on"
        case .lightOff: return "Light off"
        case .dimLight: return "Dim light"
        case .brighter: return "Brighter"
        case .darker: return "Darker"
        case .openWindow: return "Open window"
        case .closeWindow: return "Close window"
        case .openShades: return "Open shades"
        case .closeShades: return "Close shades"
        case .airConditioning: return "Air conditioning"
        case .heat: return "Heat"
        case .sayAgain: return "Say again"
        case .stop: return "Stop"
        case .who: return "Who"
        case .what: return "What"
        case .when: return "When"
        case .where: return "Where"
        case .why: return "Why"
        case .how: return "How"
        case .really: return "Really?"
        case .yes: return "Yes"
        case .no: return "No"
        case .thankYou: return "Thank you"
        case .okay: return "Okay"
        case .dontKnow: return "Don't know"
        case .good: return "Good"
        case .bad: return "Bad"
        case .better: return "Better"
        case .worse: return "Worse"
        case .tooFast: return "Too fast"
        case .tooSlow: return "Too slow"
        case .cooler: return "Cooler"
        case .warmer: return "Warmer"
        case .tooCold: return "Too cold"
        case .tooWarm: return "Too warm"
        case .justRight: return "Just right"
        case .awake: return "Awake"
        case .finished: return "I'm finished"
        }
    }
    
    var textToSpeak: String {
        switch self {
        case .hello: return "Hello"
        case .goodbye: return "Good bye"
        case .goodMorning: return "Good morning"
        case .goodNight: return "Good night"
        case .goodAfternoon: return "Good afternoon"
        case .goodDay: return "Good day"
        case .happy: return "I'm happy"
        case .mad: return "I'm mad"
        case .sad: return "I'm sad"
        case .upset: return "I'm upset"
        case .funny: return "That's funny"
        case .tired: return "I'm tired"
        case .excited: return "I'm excited"
        case .confused: return "I'm confused"
        case .full: return "I'm full"
        case .loveYou: return "I love you"
        case .hurt: return "That hurts"
        case .pain: return "I'm in pain"
        case .sick: return "I feel sick"
        case .bathroom: return "I need to use the bathroom"
        case .medicine: return "I need medicine"
        case .nurse: return "I need a nurse"
        case .doctor: return "I need a doctor"
        case .slower: return "Slower"
        case .faster: return "Faster"
        case .thirsty: return "I'm thirsty"
        case .hungry: return "I'm hungry"
        case .inclineBed: return "Incline my bed please"
        case .declineBed: return "Decline my bed please"
        case .layDown: return "I want to lay down"
        case .standUp: return "I want to stand up"
        case .sitUp: return "I want to sit up"
        case .sitDown: return "I want to sit down"
        case .more: return "More please"
        case .less: return "Less please"
        case .tissue: return "I need a tissue"
        case .go: return "Go"
        case .hear: return "I can't hear you"
        case .helpMe: return "Can you help me please?"
        case .lightOn: return "Can you please turn the light on?"
        case .lightOff: return "Can you please turn the light off?"
        case .dimLight: return "Dim the lights more please"
        case .brighter: return "Brighten the lights more please"
        case .darker: return "Darker please"
        case .openWindow: return "Can you please open the window?"
        case .closeWindow: return "Can you please close the window?"
        case .openShades: return "Can you please open the shades?"
        case .closeShades: return "Can you please close the shades?"
        case .airConditioning: return "Can you turn on the air conditioning please?"
        case .heat: return "Can you turn on the heat please?"
        case .sayAgain: return "Can you please repeat that?"
        case .stop: return "Stop"
        case .who: return "Who?"
        case .what: return "What?"
        case .when: return "When?"
        case .where: return "Where?"
        case .why: return "Why?"
        case .how: return "How?"
        case .really: return "Really?"
        case .yes: return "Yes"
        case .no: return "No"
        case .thankYou: return "Thank you"
        case .okay: return "Okay"
        case .dontKnow: return "I don't know"
        case .good: return "Good"
        case .bad: return "Bad"
        case .better: return "Better"
        case .worse: return "Worse"
        case .tooFast: return "Too fast"
        case .tooSlow: return "Too slow"
        case .cooler: return "Cooler please"
        case .warmer: return "Warmer please"
        case .tooCold: return "Too cold"
        case .tooWarm: return "Too warm"
        case .justRight: return "Just right"
        case .awake: return "I'm awake"
        case .finished: return "I'm finished"
        }
    }
}
