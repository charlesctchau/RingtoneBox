import SwiftUI

private struct B2NDButtonBody<Background: ShapeStyle>: View {
    let configuration: ButtonStyleConfiguration
    let background: Background
    let foreground: Color
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, 20)
            .background(background, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        B2NDButtonBody(configuration: configuration, background: Palette.primaryFill, foreground: Palette.ink)
            .shadow(color: Palette.primaryFill.opacity(0.6), radius: 10, y: 5)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func makeBody(configuration: Configuration) -> some View {
        let solid = reduceTransparency || contrast == .increased
        B2NDButtonBody(configuration: configuration,
                       background: solid ? AnyShapeStyle(Color(.tertiarySystemBackground)) : AnyShapeStyle(.thinMaterial),
                       foreground: Color.primary)
            .overlay(Capsule().strokeBorder(Color.primary.opacity(solid ? 0.3 : 0.12), lineWidth: solid ? 1.5 : 1))
    }
}

struct ExportButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        B2NDButtonBody(configuration: configuration,
                       background: LinearGradient(colors: [Palette.exportStart, Palette.exportEnd],
                                                  startPoint: .leading, endPoint: .trailing),
                       foreground: Palette.ink)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var b2ndPrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}
extension ButtonStyle where Self == SecondaryButtonStyle {
    static var b2ndSecondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}
extension ButtonStyle where Self == ExportButtonStyle {
    static var b2ndExport: ExportButtonStyle { ExportButtonStyle() }
}
