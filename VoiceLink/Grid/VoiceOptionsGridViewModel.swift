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
    }
}
