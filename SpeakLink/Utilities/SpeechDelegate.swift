//
//  SpeechDelegate.swift
//  SpeakLink
//
//  Created by Filip Brej on 3/11/25.
//

import AVKit
import Foundation

final class SpeechDelegate: NSObject, AVSpeechSynthesizerDelegate {
    let onFinish: () -> Void
    
    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
        super.init()
    }
    
    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        onFinish()
    }
}
