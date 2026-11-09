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

enum Theme {
    static let cornerRadius: CGFloat = 22
    static let smallCornerRadius: CGFloat = 14
    static let spacing: CGFloat = 16

    static let accent = Color(light: Color(red: 0.25, green: 0.48, blue: 0.38),
                              dark: Color(red: 0.33, green: 0.60, blue: 0.48))

    static let premium = Color(light: Color(red: 0.33, green: 0.35, blue: 0.60),
                               dark: Color(red: 0.62, green: 0.64, blue: 0.88))

    static let accentGradient = LinearGradient(colors: [accent], startPoint: .top, endPoint: .bottom)
    static let premiumGradient = LinearGradient(colors: [premium], startPoint: .top, endPoint: .bottom)
}

extension Color {
    init(light: Color, dark: Color) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}

extension View {
    func cardStyle(padding: CGFloat = Theme.spacing) -> some View {
        self
            .padding(padding)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
            )
    }
}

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
