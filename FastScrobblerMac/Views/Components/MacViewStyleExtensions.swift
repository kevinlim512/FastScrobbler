import SwiftUI

extension View {
    @ViewBuilder
    func onValueChange<Value: Equatable>(
        of value: Value,
        perform action: @escaping (_ newValue: Value) -> Void
    ) -> some View {
        if #available(macOS 14.0, *) {
            onChange(of: value) { _, newValue in
                action(newValue)
            }
        } else {
            onChange(of: value, perform: action)
        }
    }
}

extension View {
    @ViewBuilder
    func pillButtonBorder() -> some View {
        if #available(macOS 14.0, *) {
            self.buttonBorderShape(.capsule)
        } else {
            self.buttonBorderShape(.roundedRectangle)
        }
    }

    func prominentButtonBackground(_ color: Color) -> some View {
        self.background {
            Capsule(style: .continuous)
                .fill(color.opacity(0.1))
        }
    }

    func brightButtonBorder(_ color: Color, showsShadow: Bool = true) -> some View {
        self.overlay {
            Capsule(style: .continuous)
                .strokeBorder(color.opacity(0.75), lineWidth: 1.5)
                .shadow(color: showsShadow ? color.opacity(0.66) : .clear, radius: 20, x: 0, y: 0)
                .shadow(color: showsShadow ? color.opacity(0.54) : .clear, radius: 10, x: 0, y: 0)
        }
    }
}
