//
//  Haptics.swift
//  Melo-Controller
//
//  Created by Stossy11 on 8/3/2025.
//

import SwiftUI
#if !os(Android)
import UIKit
#endif

class Haptics {
    static let shared = Haptics()
    
    private init() { }

    #if os(Android)
    enum FeedbackStyle { case light, medium, heavy, soft, rigid }
    enum FeedbackType { case success, warning, error }

    func play(_ feedbackStyle: FeedbackStyle) {}

    func notify(_ feedbackType: FeedbackType) {}
    #else
    func play(_ feedbackStyle: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: feedbackStyle).impactOccurred()
    }
    
    func notify(_ feedbackType: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(feedbackType)
    }
    #endif
}


