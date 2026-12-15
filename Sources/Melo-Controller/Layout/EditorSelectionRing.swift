//
//  EditorSelectionRing.swift
//  Melo-Controller
//

import SwiftUI

struct EditorSelectionRing: ViewModifier {
    let isSelected: Bool
    var isCircular: Bool = true
    var tint: Color = .blue
    
    func body(content: Content) -> some View {
        content
            .overlay {
                Group {
                    if isCircular {
                        Circle()
                            .strokeBorder(tint, lineWidth: 2.5)
                    } else {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(tint, lineWidth: 2.5)
                    }
                }
                .padding(-7)
                .opacity(isSelected ? 1 : 0)
                .animation(.easeOut(duration: 0.16), value: isSelected)
            }
    }
}

extension View {
    func editorSelectionRing(isSelected: Bool, isCircular: Bool = true, tint: Color = .blue) -> some View {
        modifier(EditorSelectionRing(isSelected: isSelected, isCircular: isCircular, tint: tint))
    }
}
