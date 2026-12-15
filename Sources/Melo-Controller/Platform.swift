//
//  Platform.swift
//  Melo-Controller
//

import SwiftUI
#if os(Android)
import Observation
#else
import Combine
import UIKit
#endif

#if os(Android)
public typealias ControllerObservable = Observable
#else
public typealias ControllerObservable = ObservableObject
#endif

@MainActor
enum DeviceInfo {
    static var isPad: Bool {
        #if os(Android)
        false
        #else
        UIDevice.current.userInterfaceIdiom == .pad
        #endif
    }
}
