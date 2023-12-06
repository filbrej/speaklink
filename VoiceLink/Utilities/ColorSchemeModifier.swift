//
//  ColorSchemeModifier.swift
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

struct ColorSchemeModifier: ViewModifier {

    @AppStorage(AppStorageValue.appAppearance) var selectedAppearance: AppAppearance = .system
    var colorScheme: ColorScheme

    func body(content: Content) -> some View {
        switch selectedAppearance {
        case .light:
            return content.preferredColorScheme(.light)
        case .dark:
            return content.preferredColorScheme(.dark)
        case .system:
            return content.preferredColorScheme(.none)
        }
    }
}
