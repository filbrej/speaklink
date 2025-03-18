//
//  UserDefaults+Ext.swift
//  SpeakLink
//
//  Created by Filip Brej on 3/13/25.
//

import Foundation

extension UserDefaults {
    static let favoritesKey = "userFavoritePhrases"
    
    func saveFavoritePhrases(_ phrases: Set<Phrase>) {
        // Convert Phrase enums to their indices in the allCases array
        let phraseIndices = phrases.compactMap { phrase -> Int? in
            return Phrase.allCases.firstIndex(of: phrase)
        }
        set(phraseIndices, forKey: Self.favoritesKey)
    }
    
    func loadFavoritePhrases() -> Set<Phrase> {
        guard let phraseIndices = array(forKey: Self.favoritesKey) as? [Int] else {
            return []
        }
        
        // Convert indices back to Phrase enums
        var favorites = Set<Phrase>()
        let allCases = Array(Phrase.allCases)
        
        phraseIndices.forEach { index in
            if index >= 0 && index < allCases.count {
                favorites.insert(allCases[index])
            }
        }
        
        return favorites
    }
}
