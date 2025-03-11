//
//  TabContainerView.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/23/23.
//

import SwiftUI

struct TabsContainerView: View {
    @Environment(\.colorScheme) var colorScheme
    @State private var selectedTab = Tab.phrases
    @Namespace private var namespace
    
    private enum Tab: String {
        case phrases, custom, settings
        
        var title: String {
            rawValue.capitalized
        }
        
        var icon: String {
            switch self {
            case .phrases: "square.grid.3x3.fill"
            case .custom: "keyboard.fill"
            case .settings: "gearshape.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .phrases: .mint
            case .custom: .purple
            case .settings: .orange
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ZStack {
                    TabView(selection: $selectedTab) {
                        NavigationStack {
                            PhrasesScreen()
                        }
                        .tag(Tab.phrases)
                        
                        NavigationStack {
                            CustomPhraseEntryScreen()
                        }
                        .tag(Tab.custom)
                        
                        NavigationStack {
                            SettingsScreen()
                        }
                        .tag(Tab.settings)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .ignoresSafeArea(.keyboard)
                    
                    VStack {
                        Spacer()
                        customTabBar
                    }
                    .ignoresSafeArea(.keyboard)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .modifier(ColorSchemeModifier(colorScheme: colorScheme))
        .onAppear {
            ReviewManager.requestReview()
        }
    }
    
    @ViewBuilder
    private func tabView(tab: Tab) -> some View {
        VStack(spacing: 6) {
            ZStack {
                if selectedTab == tab {
                    Circle()
                        .fill(colorScheme == .dark ? .white : .black)
                        .matchedGeometryEffect(id: "TAB_BG", in: namespace)
                        .frame(width: 40, height: 40)
                }
                
                Image(systemName: tab.icon)
                    .font(.system(size: selectedTab == tab ? 20 : 18))
                    .foregroundStyle(selectedTab == tab ? (colorScheme == .dark ? .black : .white) : (colorScheme == .dark ? Color.white : .black).opacity(0.7))
                    .symbolEffect(
                        .bounce.up.byLayer,
                        options: .speed(1.5),
                        value: selectedTab == tab
                    )
                    .scaleEffect(selectedTab == tab ? 1.1 : 1.0)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedTab == tab)
            }
            
            Text(tab.title)
                .font(.caption2)
                .fontWeight(selectedTab == tab ? .bold : .medium)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .opacity(selectedTab == tab ? 1 : 0.7)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedTab = tab
            }
            
            // Enhanced haptic feedback
            let generator = UIImpactFeedbackGenerator(style: .soft)
            generator.prepare()
            generator.impactOccurred(intensity: 0.8)
        }
    }
    
    private var customTabBar: some View {
        HStack {
            ForEach([Tab.phrases, Tab.custom, Tab.settings], id: \.self) { tab in
                tabView(tab: tab)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .background {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(colorScheme == .dark ? Color(uiColor: .systemGray6) : Color(uiColor: .systemGray5))
                .shadow(color: (colorScheme == .dark ? Color.white : .black).opacity(0.1), radius: 15, y: 5)
        }
        .padding(.horizontal)
        .padding(.bottom, max(UIApplication.shared.windows.first?.safeAreaInsets.bottom ?? 0, 20))
    }
}

#Preview {
    TabsContainerView()
}
