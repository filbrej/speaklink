//
//  UserDefaults+Ext.swift
//  SpeakLink
//
//  Created by Filip Brej on 3/13/25.
//

import Foundation

extension UserDefaults {

    func saveFavoritePhrases(_ phrases: Set<Phrase>) {
        // Store raw values so favorites survive adding or reordering Phrase cases
        set(phrases.map(\.rawValue), forKey: AppStorageKeys.favoritePhraseIDs)
    }

    func loadFavoritePhrases() -> Set<Phrase> {
        migrateLegacyFavoritePhrases()

        guard let phraseIDs = stringArray(forKey: AppStorageKeys.favoritePhraseIDs) else {
            return []
        }

        return Set(phraseIDs.compactMap(Phrase.init(rawValue:)))
    }

    // Older versions stored favorites as indices into Phrase.allCases.
    // Convert them once using the current case order, which matches the order they were saved with.
    private func migrateLegacyFavoritePhrases() {
        guard let phraseIndices = array(forKey: AppStorageKeys.legacyFavoritePhraseIndices) as? [Int] else {
            return
        }

        let allCases = Array(Phrase.allCases)
        let favorites = phraseIndices.compactMap { index in
            allCases.indices.contains(index) ? allCases[index] : nil
        }

        saveFavoritePhrases(Set(favorites))
        removeObject(forKey: AppStorageKeys.legacyFavoritePhraseIndices)
    }
}
