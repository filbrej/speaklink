//
//  ReviewManager.swift
//  SpeakLink
//
//  Created by Filip Brej on 12/6/23.
//

import StoreKit
import Foundation

final class ReviewManager {
    
    @MainActor
    static func requestReview() async {
        var timesUserOpenedApp = UserDefaults.standard.integer(forKey: AppStorageKeys.appStartups)
        timesUserOpenedApp += 1
        UserDefaults.standard.set(timesUserOpenedApp, forKey: AppStorageKeys.appStartups)
        
        let infoDictionaryKey = kCFBundleVersionKey as String
        guard let currentVersion = Bundle.main.object(forInfoDictionaryKey: infoDictionaryKey) as? String
            else { fatalError("Expected to find a bundle version in the info dictionary") }

        let lastVersionPromptedForReview = UserDefaults.standard.string(forKey: AppStorageKeys.lastVersionPromptedForReview)
        
        await MainActor.run {
            let scenes = UIApplication.shared.connectedScenes
            let activeScene = scenes.first(where: { $0.activationState == .foregroundActive })
            
            guard let scene = activeScene as? UIWindowScene,
                  timesUserOpenedApp > 10,
                  currentVersion != lastVersionPromptedForReview
            else { return }
            
            AppStore.requestReview(in: scene)
            
            UserDefaults.standard.set(currentVersion, forKey: AppStorageKeys.lastVersionPromptedForReview)
        }
    }
    
    static func routeToReview() {
        guard let writeReviewURL = URL(string: "https://apps.apple.com/app/id6476587035?action=write-review")
            else { fatalError("Expected a valid URL") }
        UIApplication.shared.open(writeReviewURL, options: [:], completionHandler: nil)
    }
}
