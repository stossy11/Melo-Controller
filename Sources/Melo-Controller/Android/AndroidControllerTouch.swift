//
//  AndroidControllerTouch.swift
//  Melo-Controller
//
//  SwiftUI version of ControllerButton.swift for Android, where UIKit is unavailable. It keeps the same
//  behaviour: each button counts its presses, and a finger can slide from one button onto another.
//

#if os(Android)
// Only SwiftUI here: on Android it declares its own CGFloat/CGPoint/CGSize, which clash with Foundation's.
import SwiftUI

@MainActor
final class ControllerTouchRouter {
    static let shared = ControllerTouchRouter()
    private init() {}

    /// A registered button. Frames are in global coordinates.
    final class Target {
        var frame: CGRect = .zero
        var isCircular = true
        var acceptsSlide = true
        var onPress: () -> Void = {}
        var onRelease: () -> Void = {}

        private var pressCount = 0

        func beginPress() {
            pressCount += 1
            if pressCount == 1 { onPress() }
        }

        func endPress() {
            guard pressCount > 0 else { return }
            pressCount -= 1
            if pressCount == 0 { onRelease() }
        }

        func cancelPress() {
            guard pressCount > 0 else { return }
            pressCount = 0
            onRelease()
        }

        func score(for point: CGPoint) -> CGFloat? {
            guard frame.width > 0, frame.height > 0 else { return nil }
            let nx = (point.x - frame.midX) / (frame.width / 2)
            let ny = (point.y - frame.midY) / (frame.height / 2)
            let score = isCircular ? (nx * nx + ny * ny).squareRoot() : max(abs(nx), abs(ny))
            return score <= 1 ? score : nil
        }
    }

    private var targets: [ObjectIdentifier: Target] = [:]
    private var owners: [Int: Target] = [:]
    private var tracked: Set<Int> = []
    private var nextTouch = 0

    func register(_ target: Target) {
        targets[ObjectIdentifier(target)] = target
    }

    func unregister(_ target: Target) {
        targets[ObjectIdentifier(target)] = nil
        for (touch, owner) in owners where owner === target {
            owners[touch] = nil
        }
        target.cancelPress()
    }

    /// Starts tracking a touch that went down on `target`. Returns the touch's identifier.
    func touchBegan(on target: Target) -> Int {
        nextTouch += 1
        owners[nextTouch] = target
        tracked.insert(nextTouch)
        target.beginPress()
        return nextTouch
    }

    func touchMoved(_ touch: Int, to point: CGPoint, slideEnabled: Bool) {
        guard slideEnabled, tracked.contains(touch) else { return }
        let current = owners[touch]
        let next = target(at: point)
        guard next !== current else { return }

        current?.endPress()
        owners[touch] = next
        next?.beginPress()
    }

    func touchEnded(_ touch: Int) {
        tracked.remove(touch)
        owners.removeValue(forKey: touch)?.endPress()
    }

    private func target(at point: CGPoint) -> Target? {
        var best: Target?
        var bestScore = CGFloat.greatestFiniteMagnitude

        for candidate in targets.values where candidate.acceptsSlide {
            if let score = candidate.score(for: point), score < bestScore {
                bestScore = score
                best = candidate
            }
        }

        return best
    }
}

/// Holds the identifier of the touch a button is currently tracking.
final class TouchState {
    var touch: Int?
}

/// Touch area for a controller button. Same interface as the UIKit version.
struct ControllerUIButtonViewRepresentable: View {
    let onPress: () -> Void
    let onRelease: () -> Void
    var isCircular: Bool = true
    var slideEnabled: Bool = true
    var acceptsSlide: Bool = true

    @State var target = ControllerTouchRouter.Target()
    @State var state = TouchState()

    var body: some View {
        // Handlers capture view state, so refresh them on every update, as updateUIView does on iOS.
        let _ = apply()

        GeometryReader { proxy in
            let frame = proxy.frame(in: .global)

            Color.white.opacity(0.001)
                .onAppear {
                    target.frame = frame
                    ControllerTouchRouter.shared.register(target)
                }
                .onChange(of: frame) { newFrame in
                    target.frame = newFrame
                }
                .onDisappear {
                    if let touch = state.touch {
                        ControllerTouchRouter.shared.touchEnded(touch)
                        state.touch = nil
                    }
                    ControllerTouchRouter.shared.unregister(target)
                }
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .global)
                        .onChanged { value in
                            if let touch = state.touch {
                                ControllerTouchRouter.shared.touchMoved(touch, to: value.location, slideEnabled: slideEnabled)
                            } else if target.score(for: value.startLocation) != nil {
                                // Like point(inside:) on iOS: circular buttons ignore presses outside the circle.
                                state.touch = ControllerTouchRouter.shared.touchBegan(on: target)
                            }
                        }
                        .onEnded { _ in
                            if let touch = state.touch {
                                ControllerTouchRouter.shared.touchEnded(touch)
                                state.touch = nil
                            }
                        }
                )
        }
    }

    private func apply() {
        target.onPress = onPress
        target.onRelease = onRelease
        target.isCircular = isCircular
        target.acceptsSlide = acceptsSlide
    }
}
#endif
