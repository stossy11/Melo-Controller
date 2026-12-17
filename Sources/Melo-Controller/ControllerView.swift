//
//  ControllerView.swift
//  Melo-Controller
//
//  Created by Stossy11 on 16/7/2024.
//

import SwiftUI
#if !os(Android)
import GameController
import CoreMotion
#endif

/// A closure type used to build an individual button in a custom controller layout.
/// Receives a ``VirtualControllerButton`` and returns a type-erased view.
public typealias SubView = (VirtualControllerButton) -> AnyView

/// A closure type used to build a joystick in a custom controller layout.
///
/// Parameters:
/// - `String`: The joystick ID (e.g. `"leftJoystick"`, `"rightJoystick"`)
/// - `Bool`: `true` if this is the right stick (`iscool`)
/// - `Binding<Bool>`: Controls whether the overlapping D-pad / ABXY overlay is hidden
public typealias JoystickSubView = (String, Bool, Binding<Bool>) -> AnyView

/// A full on-screen nintendo-style game controller  as a SwiftUI view.
///
/// `ControllerView` handles orientation changes, layout persistence, and edit mode.
/// By default it renders a standard portrait or landscape layout automatically.
/// Pass a `customControllerLayout` closure to provide your own arrangement of buttons and sticks.
///
/// **Basic usage (default layout):**
/// ```swift
/// ControllerView(controller: myController, isEditing: false)
/// ```
///
/// **Custom layout:**
/// ```swift
/// ControllerView(controller: myController, isEditing: false) { button, joystick, isPortrait in
///     HStack {
///         joystick("leftJoystick", false, $hideDpad)
///         Spacer()
///         joystick("rightJoystick", true, $hideABXY)
///     }
/// }
/// ```
public struct ControllerView: View {
    var gameId: String?
    var gameName: String?
    let isPad = DeviceInfo.isPad
    var controller: any Controller
    @State var layout: LayoutConfig = LayoutConfig()
    #if os(Android)
    @State var controllerHandler = ControllerHandler()
    #else
    @StateObject var controllerHandler = ControllerHandler()
    #endif
    @AppStorage("On-ScreenControllerScale") var controllerScale: Double = 1.0
    @Binding var stickButton: Bool
    @State var _hideDpad = false
    @State var _hideABXY = false
    
    @State var selectedButton: String?
    @State var selectedJoystick: String?
    @Environment(\.verticalSizeClass) var verticalSizeClass
    @State var showEditControls = true
    @State var isEditing: Bool = false
    private var isEditingInput: Bool
    
    var hideDpad: Binding<Bool> {
        .init {
            layout.joysticks["leftJoystick"]?.hide != false ? _hideDpad : false
        } set: { cool in
            layout.joysticks["leftJoystick"]?.hide != false ? _hideDpad = cool : ()
        }
    }
    
    var hideABXY: Binding<Bool> {
        .init {
            layout.joysticks["rightJoystick"]?.hide != false ? _hideABXY : false
        } set: { cool in
            layout.joysticks["rightJoystick"]?.hide != false ? _hideABXY = cool : ()
        }
    }

    /// An optional closure that replaces the built-in portrait/landscape layouts.
    ///
    /// The closure receives:
    /// - A ``SubView`` factory:  call it with any ``VirtualControllerButton`` to get a fully wired, editable button view.
    /// - A ``JoystickSubView`` factory: call it with an ID, `iscool`, and a `showBackground` binding to get a wired joystick.
    /// - A `Bool` indicating whether the device is currently in portrait orientation.
    ///
    /// Set to `nil` (the default) to use the automatic portrait/landscape layout.
    @State var customControllerLayout: ((@escaping SubView, @escaping JoystickSubView, Bool) -> AnyView)? = nil

    /// Creates a `ControllerView` with a custom button/joystick layout.
    ///
    /// - Parameters:
    ///   - controller: The ``Controller`` object that receives all button and stick input and if the controller should.
    ///     be pushed up/down or not via `Spacer` in `landscapeLayout`.
    ///   - isEditing: Pass `true` to enter edit mode, where buttons and sticks can be
    ///     repositioned and scaled. Pass `false` for normal play.
    ///   - gameId: An optional identifier used to load and save a per-game layout.
    ///     Pass `nil` to use the global layout.
    ///   - gameName: An optional display name for the game, shown in the layout editor
    ///     instead of `gameId`. The layout is still saved under `gameId`.
    ///   - stickButton: An optional `Binding<Bool>` to show L3 and R3 controller buttons.
    ///   - customControllerLayout: A `@ViewBuilder` closure that composes your own
    ///     controller UI using the provided ``SubView`` and ``JoystickSubView`` factories.
    ///     The `Bool` argument is `true` when the device is in portrait orientation,
    ///     which you can use to switch between layouts.
    public init<V: View>(
        controller: any Controller,
        isEditing: Bool,
        gameId: String? = nil,
        gameName: String? = nil,
        stickButton: Binding<Bool> = .constant(false),
        @ViewBuilder customControllerLayout: @escaping (@escaping SubView, @escaping JoystickSubView, Bool) -> V
    ) {
        self.isEditingInput = isEditing
        self._isEditing = State(initialValue: isEditing)
        self.gameId = gameId
        self.gameName = gameName
        self.controller = controller
        self._customControllerLayout = State(initialValue: { s1, s2, s3 in AnyView(customControllerLayout(s1, s2, s3)) })
        self._stickButton = stickButton
    }
    
    
    /// Creates a `ControllerView` with a default button/joystick layout.
    ///
    /// - Parameters:
    ///   - controller: The ``Controller`` object that receives all button and stick input and if the controller should.
    ///     be pushed up/down or not via `Spacer` in `landscapeLayout`.
    ///   - isEditing: Pass `true` to enter edit mode, where buttons and sticks can be
    ///     repositioned and scaled. Pass `false` for normal play.
    ///   - gameId: An optional identifier used to load and save a per-game layout.
    ///     Pass `nil` to use the global layout.
    ///   - gameName: An optional display name for the game, shown in the layout editor
    ///     instead of `gameId`. The layout is still saved under `gameId`.
    ///   - stickButton: An optional `Binding<Bool>` to show L3 and R3 controller buttons.
    public init(
        controller: any Controller,
        isEditing: Bool,
        gameId: String? = nil,
        gameName: String? = nil,
        stickButton: Binding<Bool> = .constant(false),
    ) {
        self.isEditingInput = isEditing
        self._isEditing = State(initialValue: isEditing)
        self.gameId = gameId
        self.gameName = gameName
        self.controller = controller
        self._stickButton = stickButton
        
        
    }

    public var body: some View {
        ZStack {
            Group {
                if let customControllerLayout {
                    customControllerLayout(editableButton, editableJoystick, controllerHandler.isPortrait)
                } else {
                    landscapeLayout
                }
            }
            .padding()
            #if os(Android)
            .background(
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { controllerHandler.updateOrientation(for: proxy.size) }
                        .onChange(of: proxy.size) { controllerHandler.updateOrientation(for: $0) }
                }
            )
            .onChange(of: isEditingInput) { isEditing = $0 }
            .onAppear {
                loadLayout()
            }
            #else
            .onChange(of: verticalSizeClass) { _ in controllerHandler.updateOrientation() }
            .onChange(of: isEditingInput) { isEditing = $0 }
            .onAppear {
                controllerHandler.updateOrientation()
                loadLayout()
            }
            #endif

            // Edit Controls (the layout editor is not available on Android yet)
            #if !os(Android)
            if isEditing {
                if showEditControls {
                    LayoutEditorView(
                        hideDpad: $_hideDpad,
                        hideABXY: $_hideABXY,
                        isEditing: $isEditing,
                        showEditControls: $showEditControls,
                        layout: $layout,
                        selectedButton: $selectedButton,
                        selectedJoystick: $selectedJoystick,
                        gameId: gameId,
                        gameName: gameName
                    )
                    .zIndex(1)
                } else {
                    VStack {
                        HStack {
                            Button(action: {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    showEditControls = true
                                }
                            }) {
                                Image(systemName: "eye")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.primary)
                                    .padding(13)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .padding(12)

                            Spacer()
                        }

                        Spacer()
                    }
                }
            }
            #endif
        }
        #if !os(Android)
        .environmentObject(controllerHandler)
        #endif
    }

    private func loadLayout() {
        #if targetEnvironment(simulator)
        layout.triggersStacked = true
        #else
        layout = LayoutManager.shared.load(for: gameId)

        let legacyLayout = LayoutManager.shared.loadLegacy(for: gameId)
        if !legacyLayout.isEmpty && layout.buttons.isEmpty {
            layout.buttons = legacyLayout
            LayoutManager.shared.save(layout, for: gameId)
        }
        #endif
    }

    private var landscapeLayout: some View {
        VStack {
            if controller.spacers.isTop {
                Spacer()
            }
            var stacked: Bool = layout.triggersStacked
            
            HStack {
                VStack(alignment: .leading, spacing: 20) {
                    shoulderButtons(.left, stacked: stacked)
                    ZStack {
                        editableJoystick(id: "leftJoystick", showBackground: $_hideDpad)
                        dpadView
                    }
                    
                    if !stacked, stickButton && controllerHandler.isPortrait {
                        editableButton(.leftStick)
                            .padding(.horizontal)
                    }
                }
                
                if !stacked, stickButton && !controllerHandler.isPortrait {
                    editableButton(.leftStick)
                        .padding()
                    Spacer()
                    editableButton(.rightStick)
                        .padding()
                } else {
                    Spacer()
                }
                
                VStack(alignment: .trailing, spacing: 20) {
                    shoulderButtons(.right, stacked: stacked)
                    ZStack {
                        editableJoystick(id: "rightJoystick", iscool: true, showBackground: $_hideABXY)
                        abxyView
                    }
                    
                    if !stacked, stickButton && controllerHandler.isPortrait {
                        editableButton(.rightStick)
                            .padding(.horizontal)
                    }
                    
                }
            }
            
            if controller.spacers.isBottom {
                Spacer()
                    .frame(minWidth: 0, maxHeight: controllerHandler.isPortrait ? 130 : 20)
            }
        }
    }

    private var centerButtons: some View {
        Group {
            if stickButton {
                VStack {
                    HStack(spacing: 50) {
                        editableButton(.leftStick).padding()
                        Spacer()
                        editableButton(.rightStick).padding()
                    }
                    .padding(.top, 30)
                }
                .padding(.bottom, 20)
            } else {
                Spacer()
            }
        }
    }

    // MARK: - Button Groups
    
    @ViewBuilder
    private func shoulderButtons(_ side: TriggerButtonConfig, stacked: Bool) -> some View {
        if stacked {
            HStack {
                if side == .right {
                    Spacer()
                    
                    if stickButton {
                        editableButton(.rightStick)
                            .padding(.horizontal, 10)
                    }
                    
                }
                
                VStack(spacing: 30) {
                    editableShoulderButtons(side, stacked: stacked)
                }
                
                
                // .frame(width: 20 * CGFloat(controllerScale))
                if side == .left {
                    if stickButton {
                        editableButton(.leftStick)
                            .padding(.horizontal, 10)
                    }
                    
                    Spacer()
                }
            }
            .padding(.bottom, 5)
        } else {
            HStack(spacing: 20) {
                editableShoulderButtons(side, stacked: stacked)
            }
            .frame(width: 160 * CGFloat(controllerScale), height: 20 * CGFloat(controllerScale))
        }
    }
    
    @ViewBuilder
    private func editableShoulderButtons(_ leftorright: TriggerButtonConfig, stacked: Bool) -> some View {
        if stacked {
            editableButton(leftorright == .left ? .leftTrigger : .rightTrigger)
            editableButton(leftorright == .left ? .leftShoulder : .rightShoulder)
        } else {
            editableButton(leftorright == .left ? .leftTrigger : .rightShoulder)
            editableButton(leftorright == .left ? .leftShoulder : .rightTrigger)
        }
    }
    
    var verticalOffset: CGFloat {
        if controllerHandler.isPortrait {
            return 55
        }
        
        return 18
    }

    private var dpadView: some View {
        VStack(spacing: 7) {
            editableButton(.dPadUp)
                .hideWithAnimation(hideDpad)
            HStack(spacing: 22) {
                editableButton(.dPadLeft)
                Spacer(minLength: 22)
                editableButton(.dPadRight)
            }
            .hideWithAnimation(hideDpad)
            editableButton(.dPadDown)
                .hideWithAnimation(hideDpad)
                .adjacentOverlay(edge: .trailing, spacing: 20 * CGFloat(controllerScale), verticalOffset: verticalOffset) {
                    editableButton(.back)
                }
        }
        .frame(width: 145 * CGFloat(controllerScale), height: 145 * CGFloat(controllerScale))
    }

    private var abxyView: some View {
        VStack(spacing: 7) {
            editableButton(.X)
                .hideWithAnimation(hideABXY)
            HStack(spacing: 22) {
                editableButton(.Y)
                Spacer(minLength: 22)
                editableButton(.A)
            }
            .hideWithAnimation(hideABXY)
            editableButton(.B)
                .hideWithAnimation(hideABXY)
                .adjacentOverlay(edge: .leading, spacing: 20 * CGFloat(controllerScale), verticalOffset: verticalOffset) {
                    editableButton(.start)
                }
        }
        .frame(width: 145 * CGFloat(controllerScale), height: 145 * CGFloat(controllerScale))
    }

    // MARK: - Helper Methods

    private func editableButton(_ button: VirtualControllerButton) -> AnyView {
        .init(
            EditableButtonView(
                button: button,
                controller: controller,
                layout: $layout,
                gameId: gameId,
                isEditing: isEditing,
                selectedButton: $selectedButton,
                selectedJoystick: $selectedJoystick
            )
        )
    }

    private func editableJoystick(
        id: String,
        iscool: Bool = false,
        showBackground: Binding<Bool>,
    ) -> AnyView {
        .init(
            EditableJoystickView(
                id: id,
                iscool: iscool,
                controller: controller,
                showBackground: showBackground,
                layout: $layout,
                isEditing: isEditing,
                selectedJoystick: $selectedJoystick,
                selectedButton: $selectedButton,
            )
        )
    }
}

struct HideWithAnim: ViewModifier {
    var hide: Binding<Bool>
    
    func body(content: Content) -> some View {
        content
            .opacity(hide.wrappedValue ? 0 : 1)
            .allowsHitTesting(!hide.wrappedValue)
            .animation(.easeInOut(duration: 0.2), value: hide.wrappedValue)
    }
}

extension View {
    func hideWithAnimation(_ hide: Binding<Bool>) -> some View {
        self
            .modifier(HideWithAnim(hide: hide))
    }
}

enum TriggerButtonConfig {
    case left, right
}

enum AdjacentEdge {
    case leading, trailing
}

extension View {
    func adjacentOverlay<Content: View>(
        edge: AdjacentEdge,
        spacing: CGFloat = 12,
        verticalOffset: CGFloat = 0,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let alignment: Alignment = edge == .leading ? .leading : .trailing

        return overlay(alignment: alignment) {
            content()
                .fixedSize()
                .alignmentGuide(alignment.horizontal) { dimensions in
                    switch edge {
                    case .leading:
                        dimensions[.trailing] + spacing
                    case .trailing:
                        dimensions[.leading] - spacing
                    }
                }
                .alignmentGuide(alignment.vertical) { dimensions in
                    dimensions[VerticalAlignment.center] - verticalOffset
                }
        }
    }
}

extension View {
    @ViewBuilder
    internal func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition { transform(self) } else { self }
    }
}

#Preview {
    ZStack {
        Color.black
            .ignoresSafeArea()
        
        ControllerView(controller: DummyController(), isEditing: false, stickButton: .constant(false))
            .ignoresSafeArea(.all, edges: [.leading, .vertical])
    }
}
