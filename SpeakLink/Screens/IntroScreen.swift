//
//  IntroScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 3/11/25.
//

import SwiftUI

private struct IntroItem: Identifiable {
    let title: String
    let subtitle: String
    let icon: String
    var id: String { title }
}

struct IntroScreen: View {
    @State private var isAnimating = false
    @State private var showDetails = false
    @State private var showContinueButton = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    @AppStorage(AppStorageKeys.hasSeenIntro) var hasSeenIntro = false
    
    private let items: [IntroItem] = [
        .init(
            title: "Communication made simple",
            subtitle: "Speak with ease using predefined phrases or create your own.",
            icon: "message.fill"
        ),
        .init(
            title: "Quick access",
            subtitle: "Organized categories make it easy to find exactly what you need to say.",
            icon: "hand.tap.fill"
        ),
        .init(
            title: "Express yourself by drawing",
            subtitle: "Use the drawing tool to create visual messages, or just have fun.",
            icon: "pencil.tip"
        ),
        .init(
            title: "Personalize your experience",
            subtitle: "Adjust speech speed and other settings to match your preferences.",
            icon: "gearshape.fill"
        )
    ]
    
    var body: some View {
        ZStack {
            Color(UIColor.systemBackground)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: dynamicVerticalSpacing) {
                    header
                        .padding(.top, dynamicTypeSize >= .xxLarge ? 20 : 40)
                    
                    if showDetails {
                        detailsView
                            .padding(.top, dynamicVerticalSpacing)
                    }
                }
                .padding()
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaInset(edge: .bottom) {
                continueButton
                    .animation(.spring(response: 0.6, dampingFraction: 0.7), value: showContinueButton)
                    .padding(.top, 12)
                    .padding(.bottom, dynamicTypeSize >= .xxLarge ? 10 : 20)
                    .background(Color(UIColor.systemBackground))
            }
        }
        .task {
            await animateSequence()
        }
    }
    
    private var dynamicVerticalSpacing: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 24
        case .large, .xLarge:
            return 30
        case .xxLarge, .xxxLarge:
            return 36
        default:
            return 42
        }
    }
    
    private var header: some View {
        VStack(spacing: dynamicVerticalSpacing * 0.5) {
            Image(systemName: "waveform.circle.fill")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: iconSize, height: iconSize)
                .foregroundStyle(.blue.gradient)
                .symbolEffect(.pulse, options: .repeating, value: isAnimating)
                .scaleEffect(isAnimating ? 1.0 : 0.8)
                .opacity(isAnimating ? 1.0 : 0.5)
                .accessibilityHidden(true)
            
            Text("SpeakLink")
                .font(.system(size: appNameFontSize, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .opacity(isAnimating ? 1.0 : 0.0)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
        }
    }
    
    private var iconSize: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 100
        case .large, .xLarge:
            return 90
        case .xxLarge, .xxxLarge:
            return 80
        default:
            return 70
        }
    }
    
    private var appNameFontSize: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 42
        case .large, .xLarge:
            return 38
        case .xxLarge, .xxxLarge:
            return 34
        default:
            return 30
        }
    }
    
    private var detailsView: some View {
        VStack(spacing: dynamicVerticalSpacing * 0.8) {
            ForEach(items) { item in
                featuredItem(item)
            }
        }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }
    
    private var continueButton: some View {
        Button {
            hasSeenIntro = true
        } label: {
            Text("Continue")
                .font(.headline)
                .foregroundColor(.white)
                .frame(height: buttonHeight)
                .frame(maxWidth: .infinity)
                .background(Color.mint.gradient)
                .clipShape(.rect(cornerRadius: 14))
                .padding(.horizontal, dynamicTypeSize >= .xxLarge ? 10 : 30)
        }
        .opacity(showContinueButton ? 1.0 : 0.0)
        .accessibilityHint("Continues to the main app")
    }
    
    private var buttonHeight: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium, .large:
            return 55
        case .xLarge, .xxLarge:
            return 65
        default:
            return 75
        }
    }
    
    @MainActor
    private func animateSequence() async {
        withAnimation(.spring(response: 0.7, dampingFraction: 0.7)) {
            isAnimating = true
        }
        
        try? await Task.sleep(for: .milliseconds(250))
        
        var transaction = Transaction(animation: .easeInOut(duration: 0.7))
        transaction.disablesAnimations = false
        withTransaction(transaction) {
            showDetails = true
        }
        
        try? await Task.sleep(for: .milliseconds(400))
        withAnimation(.easeOut) {
            showContinueButton = true
        }
    }
    
    @ViewBuilder
    private func featuredItem(_ item: IntroItem) -> some View {
        HStack(alignment: .top, spacing: 15) {
            Image(systemName: item.icon)
                .font(.system(size: iconFontSize, weight: .semibold))
                .foregroundStyle(.blue.gradient)
                .frame(width: iconFontSize + 12)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                
                Text(item.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, dynamicTypeSize >= .xxLarge ? 10 : 20)
    }
    
    private var iconFontSize: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 28
        case .large, .xLarge:
            return 32
        case .xxLarge:
            return 36
        default:
            return 40
        }
    }
}

#Preview {
    IntroScreen()
}
