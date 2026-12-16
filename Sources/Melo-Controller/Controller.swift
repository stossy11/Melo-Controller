//
//  Controller.swift
//  Melo-Controller
//
//  Created by Stossy11 on 8/3/2026.
//

import SwiftUI

public enum SpacerPosition {
    case top
    case bottom
    case all
    case none
    
    internal var isBottom: Bool {
        self == .bottom || self == .all
    }
    
    internal var isTop: Bool {
        self == .top || self == .all
    }
}

public protocol Controller: ControllerObservable {
    func buttonPressed(_ button: VirtualControllerButton)
    func buttonReleased(_ button: VirtualControllerButton)
    
    func joystickMoved(position: CGPoint, right: Bool)
    
    var spacers: SpacerPosition { get }
}

extension Controller {
    public var spacers: SpacerPosition {
        .all
    }
}

public class DummyController: Controller {
    
    public func buttonPressed(_ button: VirtualControllerButton) {}
    public func buttonReleased(_ button: VirtualControllerButton) {}
    
    public func joystickMoved(position: CGPoint, right: Bool) {}
}
