//
//  SettingsScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 12/5/23.
//

import SwiftUI
import AVKit

struct SettingsScreen: View {
    @AppStorage("selectedAppearance") var selectedAppearance: AppAppearance = .system
    private let appearanceManager = AppearanceManager()
    
    @State var speechSpeed = 1.0

    var body: some View {
        NavigationStack {
            Form {
                Section("Speech") {
                    VStack {
                        Text("Speech speed: \(speechSpeed * 100, specifier: "%.0f")%")
                        Slider(value: $speechSpeed)
                    }
                }
                
                Section("Appearance") {
                    Group {
                        ForEach(appearanceManager.appearances) { appearance in
                            Button {
                                selectedAppearance = appearance
                            } label: {
                                HStack {
                                    Text(appearance.title)
                                    Spacer()
                                    
                                    if appearance == selectedAppearance {
                                        Image(systemName: "checkmark")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 16)
                                    }
                                }.tint(.primary)
                            }
                        }
                    }
                    .onChange(of: selectedAppearance, { _, _ in
                        appearanceManager.overrideDisplayMode()
                    })
                }

                Section("Feedback") {
                    Button("Send feedback") {
                        
                    }
                    Button("Leave a Review") {
                        
                    }
                }
                
                Section {
                    Button("Leave a tip!") {
                        
                    }
                } footer:  {
                    Text("I know, I know, we're all tired of being asked to tip everywhere. This app will never use ads, and I want to continue to make it better.")
                }
            }
            .navigationBarTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview {
    SettingsScreen()
}
