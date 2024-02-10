//
//  DeviceDetectors.swift
//  SpeakLink
//
//  Created by Filip Brej on 2/10/24.
//

import Foundation
import UIKit

var idiom : UIUserInterfaceIdiom { UIDevice.current.userInterfaceIdiom }
var isPortrait : Bool { UIDevice.current.orientation.isPortrait }

extension UIDevice {
    static var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    
    static var isIPhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }
}
