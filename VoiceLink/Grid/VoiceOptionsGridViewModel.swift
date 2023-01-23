//
//  VoiceOptionsGridViewModel.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import Foundation

final class VoiceOptionsGridViewModel: ObservableObject {
    
    private(set) var voiceOptions = VoiceOption.allCases
    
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
    }
}
