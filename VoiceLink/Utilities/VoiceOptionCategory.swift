//
//  VoiceOptionCategory.swift
//  VoiceLink
//
//  Created by Filip Brej on 7/16/23.
//

import SwiftUI

enum VoiceOptionCategory: CaseIterable {
    case greeting, request, question, feeling, response
    
    var title: String {
        switch self {
        case .greeting: "Greetings"
        case .feeling: "Feelings"
        case .request: "Requests"
        case .question: "Questions"
        case .response: "Responses"
        }
    }
    
    var options: [VoiceOption] {
        switch self {
        case .greeting:
            return [
                .hello,
                .goodbye,
                .goodMorning,
                .goodNight,
                .goodAfternoon,
                .goodDay
            ]
        case .feeling:
            return [
                .happy,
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
                .sick
            ]
        case .request:
            return [
                .bathroom,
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
                .stop
            ]
        case .question:
            return [
                .who,
                .what,
                .when,
                .where,
                .why,
                .how,
                .really
            ]
        case .response:
            return [
                .yes,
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
                .finished
            ]
        }
    }
    
    var cardColor: Color {
        switch self {
        case .greeting: Color.mint
        case .feeling: Color.orange
        case .request: Color.purple
        case .question: Color.indigo
        case .response: Color.cyan
        }
    }
}
