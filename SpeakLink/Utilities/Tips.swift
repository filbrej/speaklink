import Foundation
import TipKit

struct PhraseButtonTip: Tip {
    var title: Text {
        Text("Tap to speak")
    }

    var message: Text? {
        Text("Tap one of the tiles to speak a phrase. Make sure your device is not muted.")
    }

    var image: Image? {
        Image(systemName: "bubble.left.and.text.bubble.right")
    }
}
