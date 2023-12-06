//
//  AppearanceManager.swift
//  VoiceLink
//
//  Created by Filip Brej on 12/6/23.
//

import SwiftUI

enum AppAppearance: Int, CaseIterable, Identifiable {
    case light, dark, system
    
    var id: String { title }
    
    var title: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "System"
        }
    }
}

final class AppearanceManager {

    @AppStorage(AppStorageValue.appAppearance) var selectedAppearance: AppAppearance = .light
    private(set) var userInterfaceStyle: ColorScheme? = .dark
    private(set) var appearances = AppAppearance.allCases

    func overrideDisplayMode() {
        var userInterfaceStyle: UIUserInterfaceStyle
        
        switch selectedAppearance {
        case .light:
            userInterfaceStyle = .light
        case .dark:
            userInterfaceStyle = .dark
        case .system:
            userInterfaceStyle = .unspecified
        }
    
        UIApplication.shared.windows.first?.overrideUserInterfaceStyle = userInterfaceStyle
    }
}
