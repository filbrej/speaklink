//
//  SettingsScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 12/5/23.
//

import SwiftUI
import AVKit

struct SettingsScreen: View {
    @State private var darkModeEnabled = false

    var body: some View {
        NavigationView {
            Form {
                Section("General Settings") {
                    Toggle(isOn: $darkModeEnabled) {
                        Text("Dark Mode")
                    }
                }

                Section {
                    Button("Leave a Review") {
                        
                    }
                    Button("Leave a tip!") {
                        
                    }
                } footer: {
                    Text("I know, I know, but this app will **never** use ads. ")
                }
            }
            .navigationBarTitle("Settings")
        }
    }
}

#Preview {
    SettingsScreen()
}
