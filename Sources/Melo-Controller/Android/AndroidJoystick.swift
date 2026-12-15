//
//  AndroidJoystick.swift
//  Melo-Controller
//
//  SwiftUI version of the UIKit JoystickView for Android, with the same dead zone, sensitivity and clamping.
//

#if os(Android)
// Only SwiftUI here: on Android it declares its own CGFloat/CGPoint/CGSize, which clash with Foundation's.
import SwiftUI

struct JoystickViewRepresentable: View {
    var right: Bool
    @Binding var showBackground: Bool
    var controller: any Controller

    private let sensitivity: CGFloat = 1.2
    private let deadZone: CGFloat = 0.08

    @State var offset: CGSize = .zero
    @State var isActive = false

    init(controller: any Controller, right: Bool, showBackground: Binding<Bool>) {
        self.right = right
        self._showBackground = showBackground
        self.controller = controller
    }

    var body: some View {
        GeometryReader { proxy in
            let diameter = proxy.size.width > 0 ? proxy.size.width : 160
            let knobSize = diameter * 0.2
            // How far the knob's centre can travel: to the edge of the boundary.
            let extendedRadius = (diameter - knobSize) / 2 + knobSize / 2

            ZStack {
                Circle()
                    .fill(Color.gray.opacity(0.4))
                    .opacity(isActive ? 1 : 0)

                Circle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: knobSize * 1.25, height: knobSize * 1.25)
                    .scaleEffect(isActive ? 1.08 : 1)
                    .offset(offset)

                Circle()
                    .fill(Color.white.opacity(0.5))
                    .frame(width: knobSize, height: knobSize)
                    .scaleEffect(isActive ? 1.12 : 1)
                    .offset(offset)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .background(Color.white.opacity(0.001))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isActive {
                            withAnimation(.easeOut(duration: 0.12)) { isActive = true }
                            showBackground = true
                        }

                        let raw = CGSize(width: value.location.x - proxy.size.width / 2,
                                         height: value.location.y - proxy.size.height / 2)
                        offset = clamped(raw, to: extendedRadius)
                        controller.joystickMoved(position: normalized(offset, radius: extendedRadius), right: right)
                    }
                    .onEnded { _ in
                        controller.joystickMoved(position: .zero, right: right)
                        showBackground = false
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                            offset = .zero
                            isActive = false
                        }
                    }
            )
        }
    }

    private func length(_ x: CGFloat, _ y: CGFloat) -> CGFloat {
        (x * x + y * y).squareRoot()
    }

    private func clamped(_ raw: CGSize, to radius: CGFloat) -> CGSize {
        let distance = length(raw.width, raw.height)
        guard distance > radius, distance > 0 else { return raw }
        return CGSize(width: raw.width / distance * radius, height: raw.height / distance * radius)
    }

    private func normalized(_ offset: CGSize, radius: CGFloat) -> CGPoint {
        let rx = offset.width / radius
        let ry = offset.height / radius
        let magnitude = length(rx, ry)

        guard magnitude > deadZone else { return .zero }

        let scale = (magnitude - deadZone) / (1 - deadZone) / magnitude

        return CGPoint(
            x: max(-1, min(1, rx * scale * sensitivity)),
            y: max(-1, min(1, ry * scale * sensitivity))
        )
    }
}
#endif
