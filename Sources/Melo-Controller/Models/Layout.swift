//
//  Layout.swift
//  Melo-Controller
//
//  Created by Stossy11 on 8/3/2026.
//

#if os(Android)
import SwiftUI

extension CGSize: @retroactive Codable {
    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let width = try container.decode(CGFloat.self)
        let height = try container.decode(CGFloat.self)
        self.init(width: width, height: height)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(width)
        try container.encode(height)
    }
}
#else
import Foundation
#endif

public struct ButtonLayout: Codable, Equatable {
    public var offset: CGSize = .zero
    public var scale: CGFloat = 1.0
    public var hidden: Bool = false
    public var toggle: Bool = false
    public var dpadToJoystickl: Bool = false
}

public struct JoystickLayout: Codable, Equatable {
    public var offset: CGSize = .zero
    public var scale: CGFloat = 1.0
    public var hide: Bool = true
    public var background: Bool = false
    public var hidden: Bool = false
}

public struct LayoutConfig: Codable, Equatable {
    public var buttons: [String: ButtonLayout] = [:]
    public var joysticks: [String: JoystickLayout] = [:]
    public var triggersStacked: Bool = true
    
    public init() {}
}

