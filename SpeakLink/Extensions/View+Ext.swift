//
//  View+Ext.swift
//  SpeakLink
//
//  Created by Filip Brej on 3/13/25.
//

import SwiftUI

extension View {
    func premiumFeatureOverlay(
        for feature: PremiumFeature,
        isPresented: Binding<Bool>,
        dismissHandler: @escaping () -> Void = {}
    ) -> some View {
        self.overlay {
            if isPresented.wrappedValue {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        isPresented.wrappedValue = false
                    }
                
                SubscriptionOverlay(feature: feature, dismissHandler: dismissHandler)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3, bounce: 0.3), value: isPresented.wrappedValue)
    }
}

// MARK: - Design system

enum Theme {
    static let cornerRadius: CGFloat = 22
    static let smallCornerRadius: CGFloat = 14
    static let spacing: CGFloat = 16

    /// Muted sage green, the app's primary color. Kept calm on purpose: many users are tired,
    /// unwell or sensitive to visual noise, so color is used for meaning rather than decoration.
    /// Dark enough in both appearances for white text on buttons to stay readable.
    static let accent = Color(light: Color(red: 0.25, green: 0.48, blue: 0.38),
                              dark: Color(red: 0.33, green: 0.60, blue: 0.48))

    /// Soft slate indigo for anything Pro
    static let premium = Color(light: Color(red: 0.33, green: 0.35, blue: 0.60),
                               dark: Color(red: 0.62, green: 0.64, blue: 0.88))

    /// Flat fills, exposed as gradients so existing call sites keep working
    static let accentGradient = LinearGradient(colors: [accent], startPoint: .top, endPoint: .bottom)
    static let premiumGradient = LinearGradient(colors: [premium], startPoint: .top, endPoint: .bottom)
}

extension Color {
    /// A color that switches between light and dark appearances
    init(light: Color, dark: Color) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}

extension View {
    /// Rounded surface used for cards and grouped content
    func cardStyle(padding: CGFloat = Theme.spacing) -> some View {
        self
            .padding(padding)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
            )
    }
}

/// Quiet "PRO" label shown next to locked features
struct PremiumBadge: View {
    var body: some View {
        Text("PRO")
            .font(.caption2.weight(.bold))
            .foregroundStyle(Theme.premium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .overlay(Capsule().strokeBorder(Theme.premium.opacity(0.5), lineWidth: 1))
            .accessibilityLabel("Premium feature")
    }
}

/// Large, full-width call to action
struct PrimaryButtonStyle: ButtonStyle {
    var gradient: LinearGradient = Theme.accentGradient

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(gradient, in: RoundedRectangle(cornerRadius: Theme.smallCornerRadius, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}
