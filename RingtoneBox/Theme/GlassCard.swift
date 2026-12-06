import SwiftUI

struct GlassCard: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    let padding: CGFloat
    let cornerRadius: CGFloat
    let tint: Color?

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if reduceTransparency || contrast == .increased {
            content
                .padding(padding)
                .background(Color(.secondarySystemBackground), in: shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.3), lineWidth: 1.5))
        } else {
            content
                .padding(padding)
                .background(.ultraThinMaterial, in: shape)
                .background((tint ?? .clear).opacity(0.14), in: shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.6), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 16, y: 8)
        }
    }
}

extension View {
    func glassCard(padding: CGFloat = 20, cornerRadius: CGFloat = 28, tint: Color? = nil) -> some View {
        modifier(GlassCard(padding: padding, cornerRadius: cornerRadius, tint: tint))
    }
}
