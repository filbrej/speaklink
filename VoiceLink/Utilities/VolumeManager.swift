//
//  VolumeManager.swift
//  VoiceLink
//
//  Created by Filip Brej on 12/5/23.
//

import Foundation
import AVKit

@Observable
final class VolumeManager {
    
    var shouldPresentLowVolumeAlert = false

    init() {
        checkDeviceVolume()
    }
    
    
    func checkDeviceVolume() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setActive(true)
            let outputVolume = session.outputVolume
            shouldPresentLowVolumeAlert = (outputVolume < 0.25)
        } catch {
            debugPrint(error.localizedDescription)
        }
    }
}
