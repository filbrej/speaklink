//
//  SettingsScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 12/5/23.
//

import SwiftUI
import AVKit

struct SettingsScreen: View {
    private let appearanceManager = AppearanceManager()
    private let speechManager = SpeechManager()
    
    @AppStorage(AppStorageValue.appAppearance) var selectedAppearance: AppAppearance = .system
    @AppStorage(AppStorageValue.speechSpeed) var speechSpeed = 0.5
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Speech") {
                    VStack {
                        Text("Speech speed: \(speechSpeed * 200, specifier: "%.0f")%")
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
                                    
                                    Image(systemName: "checkmark")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 16)
                                        .opacity(appearance == selectedAppearance ? 1.0 : 0)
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
                    Text("I know, I know, we're all tired of being asked to tip everywhere. But I plan on keeping this app free to use and fee of ads, so if you find it useful, a tip goes a long way!")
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
