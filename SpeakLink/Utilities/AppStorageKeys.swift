//
//  AppStorageValues.swift
//  SpeakLink
//
//  Created by Filip Brej on 12/6/23.
//

import Foundation

struct AppStorageKeys {
    static let speechSpeed = "speechSpeed"
    static let appAppearance = "appAppearance"
    static var appStartups = "appStartups"
    static let lastVersionPromptedForReview = "lastVersionPromptedForReview"
    static let hasSeenIntro = "hasSeenIntro"
    
    // Subscription-related keys
    static let hasSeenSubscriptionOffer = "hasSeenSubscriptionOffer"
    static let lastSubscriptionPromptDate = "lastSubscriptionPromptDate"
    static let preferredSubscriptionTier = "preferredSubscriptionTier"
    
    // Custom phrase usage tracking
    static let customPhrasesUsedToday = "customPhrasesUsedToday"
    static let lastCustomPhraseDate = "lastCustomPhraseDate"
    
    // Drawing count tracking
    static let userDrawingCount = "userDrawingCount"
    
    // Favorites tracking
    static let favoritePhraseIDs = "userFavoritePhraseIDs"
    // Pre-migration storage: indices into Phrase.allCases
    static let legacyFavoritePhraseIndices = "userFavoritePhrases"
    
    // My Phrases (saved typed phrases) and typed phrase history, stored as string arrays
    static let savedPhrases = "savedPhrases"
    static let phraseHistory = "phraseHistory"
    
    // Voice and display preferences
    static let selectedVoiceIdentifier = "selectedVoiceIdentifier"
    static let speechPitch = "speechPitch"
    static let phraseTileSize = "phraseTileSize"
    static let hapticsEnabled = "hapticsEnabled"
}
