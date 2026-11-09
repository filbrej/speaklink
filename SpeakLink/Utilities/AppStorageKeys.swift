import Foundation

struct AppStorageKeys {
    static let speechSpeed = "speechSpeed"
    static let appAppearance = "appAppearance"
    static var appStartups = "appStartups"
    static let lastVersionPromptedForReview = "lastVersionPromptedForReview"
    static let hasSeenIntro = "hasSeenIntro"
    static let showOnboardingPaywall = "showOnboardingPaywall"

    static let hasSeenSubscriptionOffer = "hasSeenSubscriptionOffer"
    static let lastSubscriptionPromptDate = "lastSubscriptionPromptDate"
    static let preferredSubscriptionTier = "preferredSubscriptionTier"

    static let customPhrasesUsedToday = "customPhrasesUsedToday"
    static let lastCustomPhraseDate = "lastCustomPhraseDate"

    static let userDrawingCount = "userDrawingCount"

    static let favoritePhraseIDs = "userFavoritePhraseIDs"
    static let legacyFavoritePhraseIndices = "userFavoritePhrases"

    static let savedPhrases = "savedPhrases"
    static let phraseHistory = "phraseHistory"

    static let selectedVoiceIdentifier = "selectedVoiceIdentifier"
    static let speechPitch = "speechPitch"
    static let phraseTileSize = "phraseTileSize"
    static let hapticsEnabled = "hapticsEnabled"
}
