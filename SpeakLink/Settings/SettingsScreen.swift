//
//  SettingsScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 12/5/23.
//

import SwiftUI
import AVKit

struct SettingsScreen: View {
    private let speechManager = SpeechManager()
    
    @AppStorage(AppStorageKeys.speechSpeed) var speechSpeed = 0.5
    @AppStorage(AppStorageKeys.appAppearance) var selectedAppearance: AppAppearance = .system
    
    @State private var isPresented = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Speech") {
                    VStack {
                        Text("Speech speed: \(speechManager.speechSpeed * 200, specifier: "%.0f")%")
                        Slider(value: $speechSpeed)
                    }
                }
                
                Section("Appearance") {
                    ForEach(AppAppearance.allCases) { appearance in
                        Button {
                            selectedAppearance = appearance
                        } label: {
                            HStack {
                                Text(appearance.title)
                                Spacer()
                                Image(systemName: "checkmark")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 16)
                                    .opacity(appearance == selectedAppearance ? 1 : 0)
                            }.tint(.primary)
                        }
                    }
                }

                Section {
                    Button("Write a review 📝") {
                        ReviewManager.requestReviewManually()
                    }
                    
                    Button("Leave a tip 🫙") {
                        isPresented = true
                    }
                } header: {
                    Text("Feedback")
                } footer: {
                    Text("If you're finding this app useful, leave a review with your thoughts or suggestions!\n\nOr, if you're feeling generous, supporting my work with a tip goes a long way ❤️")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $isPresented) {
            StoreScreen()
                .presentationDetents([.medium])
        }
    }
}

#Preview {
    SettingsScreen()
}
