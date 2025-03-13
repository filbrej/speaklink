//
//  TabContainerView.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/23/23.
//

import SwiftUI

struct TabsContainerView: View {
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        TabView {
            PhrasesScreen()
                .tabItem {
                    Label("Phrases", systemImage: "square.grid.3x3.fill")
                }
            
            CustomPhraseEntryScreen()
                .tabItem {
                    Label("Custom", systemImage: "keyboard.fill")
                }
            
            DrawingScreen()
                .tabItem {
                    Label("Drawing", systemImage: "pencil.tip")
                }
            
            SettingsScreen()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(.mint)
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterial)
            appearance.backgroundColor = UIColor(colorScheme == .dark ? .black.opacity(0.5) : .white.opacity(0.5))
            
            appearance.shadowColor = UIColor.gray.withAlphaComponent(0.3)
            
            let itemAppearance = UITabBarItemAppearance()
            
            itemAppearance.normal.iconColor = UIColor(colorScheme == .dark ? .white.opacity(0.6) : .black.opacity(0.6))
            itemAppearance.normal.titleTextAttributes = [
                .font: UIFont.systemFont(ofSize: 10, weight: .medium),
                .foregroundColor: UIColor(colorScheme == .dark ? .white.opacity(0.6) : .black.opacity(0.6))
            ]
            
            itemAppearance.selected.iconColor = UIColor(.mint)
            itemAppearance.selected.titleTextAttributes = [
                .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
                .foregroundColor: UIColor(.mint)
            ]
            
            appearance.stackedLayoutAppearance = itemAppearance
            appearance.inlineLayoutAppearance = itemAppearance
            appearance.compactInlineLayoutAppearance = itemAppearance
            
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
        .modifier(ColorSchemeModifier(colorScheme: colorScheme))
        .task {
            try? await Task.sleep(for: .seconds(2))
            await ReviewManager.requestReview()
        }
    }
}

#Preview {
    TabsContainerView()
}
