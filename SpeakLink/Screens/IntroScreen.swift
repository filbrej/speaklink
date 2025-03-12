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
    var id: String { UUID().uuidString }
}

struct IntroScreen: View {
    @State private var isAnimating = false
    @State private var showDetails = false
    @State private var showContinueButton = false
    
    @AppStorage(AppStorageKeys.hasSeenIntro) var hasSeenIntro = false
    
    private let items: [IntroItem] = [
        .init(
            title: "Communication made simple",
            subtitle: "Speak with ease using predefined phrases or create your own custom speech.",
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
            title: "Personalized your experience",
            subtitle: "Adjust speech speed and other settings to match your preferences.",
            icon: "gearshape.fill"
        )
    ]
    
    var body: some View {
        ZStack {
            Color(UIColor.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                // App Icon with animation
                header
                
                if showDetails {
                    detailsView
                }
                
                Spacer()
                
                continueButton
                    .animation(.spring(response: 0.6, dampingFraction: 0.7), value: showContinueButton)
            }
            .padding()
        }
        .task {
            await animateSequence()
        }
    }
    
    private var header: some View {
        Group {
            Image(systemName: "waveform.circle.fill")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 100, height: 100)
                .foregroundStyle(.blue.gradient)
                .symbolEffect(.pulse, options: .repeating, value: isAnimating)
                .scaleEffect(isAnimating ? 1.0 : 0.8)
                .opacity(isAnimating ? 1.0 : 0.5)
            
            Text("SpeakLink")
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .opacity(isAnimating ? 1.0 : 0.0)
        }
    }
    
    private var detailsView: some View {
        VStack(spacing: 25) {
            ForEach(items) { item in
                featuredItem(item)
            }
        }.transition(.opacity.combined(with: .move(edge: .bottom)))
    }
    
    private var continueButton: some View {
        Button {
            hasSeenIntro = true
        } label: {
            Text("Continue")
                .font(.headline)
                .foregroundColor(.white)
                .frame(height: 55)
                .frame(maxWidth: .infinity)
                .background(Color.blue.gradient)
                .cornerRadius(14)
                .padding(.horizontal, 30)
        }
        .padding(.bottom, 50)
        .opacity(showContinueButton ? 1.0 : 0.0)
    }
    
    @MainActor
    private func animateSequence() async {
        withAnimation(.spring(response: 0.7, dampingFraction: 0.7)) {
            isAnimating = true
        }
        
        try? await Task.sleep(for: .seconds(1))
        
        var transaction = Transaction(animation: .easeInOut(duration: 0.7))
        transaction.disablesAnimations = false
        withTransaction(transaction) {
            showDetails = true
        }
        
        try? await Task.sleep(for: .seconds(2))
        showContinueButton = true
    }
    
    @ViewBuilder
    private func featuredItem(_ item: IntroItem) -> some View {
        HStack(alignment: .top, spacing: 15) {
            Image(systemName: item.icon)
                .font(.system(size: 28))
                .foregroundStyle(.blue.gradient)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                Text(item.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
    }
}

#Preview {
    IntroScreen()
}
