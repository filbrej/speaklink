import SwiftUI

enum PhraseCategory: CaseIterable {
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

    var phrases: [Phrase] {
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
        case .greeting: Color(red: 0.36, green: 0.62, blue: 0.50)
        case .feeling: Color(red: 0.82, green: 0.55, blue: 0.36)
        case .request: Color(red: 0.55, green: 0.47, blue: 0.72)
        case .question: Color(red: 0.36, green: 0.50, blue: 0.72)
        case .response: Color(red: 0.33, green: 0.62, blue: 0.70)
        }
    }
}

enum PhraseTileSize: Int, CaseIterable, Identifiable {
    case compact, regular, large

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .compact: "Compact"
        case .regular: "Regular"
        case .large: "Large"
        }
    }

    var minimumWidth: CGFloat {
        switch self {
        case .compact: 110
        case .regular: 150
        case .large: 220
        }
    }
}
