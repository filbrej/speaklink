import AVKit
import SwiftUI

final class SpeechManager {
    @AppStorage(AppStorageKeys.speechSpeed) var speechSpeed = 0.5

    static func utterance(for text: String, allowCustomVoice: Bool) -> AVSpeechUtterance {
        let defaults = UserDefaults.standard
        let utterance = AVSpeechUtterance(string: text)

        let speed = defaults.object(forKey: AppStorageKeys.speechSpeed) as? Double ?? 0.5
        utterance.rate = Float(speed)

        if allowCustomVoice,
           let identifier = defaults.string(forKey: AppStorageKeys.selectedVoiceIdentifier),
           let voice = AVSpeechSynthesisVoice(identifier: identifier) {
            utterance.voice = voice
        } else {
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        }

        if allowCustomVoice {
            utterance.pitchMultiplier = Float(defaults.object(forKey: AppStorageKeys.speechPitch) as? Double ?? 1.0)
        }

        return utterance
    }
}
