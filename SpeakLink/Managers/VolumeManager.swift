//
//  VolumeManager.swift
//  SpeakLink
//
//  Created by Filip Brej on 12/5/23.
//

import Foundation
import AVKit

@Observable
final class VolumeManager {
    
    var shouldPresentLowVolumeAlert = false
    private var lastCheckTime: Date?
    private let checkCooldown: TimeInterval = 300 // 5 minutes

    init() { }
    
    func checkDeviceVolume() {
        // Only check if cooldown period has passed
        if let lastCheck = lastCheckTime,
           Date().timeIntervalSince(lastCheck) < checkCooldown {
            return
        }
        
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setActive(true)
            let outputVolume = session.outputVolume
            shouldPresentLowVolumeAlert = (outputVolume < 0.25)
            lastCheckTime = Date()
        } catch {
            debugPrint(error.localizedDescription)
        }
    }
}
