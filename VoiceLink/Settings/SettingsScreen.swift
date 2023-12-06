//
//  SettingsScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 12/5/23.
//

import SwiftUI
import AVKit

struct SettingsScreen: View {
    private let speechManager = SpeechManager()
    
    @AppStorage(AppStorageValue.speechSpeed) var speechSpeed = 0.5
    @AppStorage(AppStorageValue.appAppearance) var selectedAppearance: AppAppearance = .system
    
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
