//
//  SettingsScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 10/30/23.
//

import SwiftUI

struct SettingsScreen: View {
    var body: some View {
        NavigationStack {
            Form {
                Section("General") {
                    NavigationLink("Speech volume", destination: Text("destination"))
                    NavigationLink("Speech speed", destination: Text("destination"))
                    NavigationLink("Voice options", destination: Text("destination"))
                }
                
                Section("Connectivity") {
                    NavigationLink("Connect to a device", destination: Text("destination"))
                }
                
                Section {
                    NavigationLink("Leave a review", destination: Text("destination"))
                    NavigationLink("Send feedback to the developer", destination: Text("destination"))
                } footer: {
                    Text("If you're having issues or there's something you want added to the app, let me know!")
                }
                
                Section {
                    NavigationLink("Leave a tip", destination: Text("destination"))
                } footer: {
                    Text("Leave a tip!")
                }
            }.navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsScreen()
}
