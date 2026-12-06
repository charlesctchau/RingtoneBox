import SwiftUI

struct ButtonMetrics: Equatable {
    var height: CGFloat
    var horizontalPadding: CGFloat
    static let standard = ButtonMetrics(height: 56, horizontalPadding: 20)
    static let bar = ButtonMetrics(height: 52, horizontalPadding: 12)
    static let transport = ButtonMetrics(height: 56, horizontalPadding: 6)
}

private struct ButtonMetricsKey: EnvironmentKey {
    static let defaultValue = ButtonMetrics.standard
}

extension EnvironmentValues {
    var b2ndButtonMetrics: ButtonMetrics {
        get { self[ButtonMetricsKey.self] }
        set { self[ButtonMetricsKey.self] = newValue }
    }
}

private struct B2NDButtonBody<Background: ShapeStyle>: View {
    let configuration: ButtonStyleConfiguration
    let background: Background
    let foreground: Color
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.b2ndButtonMetrics) private var metrics

    var body: some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: metrics.height)
            .padding(.horizontal, metrics.horizontalPadding)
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

/// Small pill button for rows of controls (nudge, previous / next section).
struct CompactButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.footnote.weight(.bold))
            .foregroundStyle(Color.primary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 6)
            .background(reduceTransparency ? AnyShapeStyle(Color(.tertiarySystemBackground)) : AnyShapeStyle(.thinMaterial), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.15), lineWidth: 1))
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
    }
}

extension ButtonStyle where Self == CompactButtonStyle {
    static var b2ndCompact: CompactButtonStyle { CompactButtonStyle() }
}
