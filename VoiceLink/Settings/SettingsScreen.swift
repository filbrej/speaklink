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

    var body: some View {
        NavigationStack {
            Form {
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
