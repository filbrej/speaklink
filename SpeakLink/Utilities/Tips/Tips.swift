//
//  PhraseTips.swift
//  SpeakLink
//
//  Created by Filip Brej on 2/6/24.
//

import Foundation
import TipKit

/// A tip displayed on the phrases screen to tell users how the phrase tiles work.
struct PhraseButtonTip: Tip {
    var title: Text {
        Text("Tap to speak")
    }
    
    var message: Text? {
        Text("Tap a phrase tile to speak a phrase.")
    }
    
    var image: Image? {
        Image(systemName: "bubble.left.and.text.bubble.right")
    }
}
