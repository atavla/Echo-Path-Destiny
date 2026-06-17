import SwiftUI
import UIKit
import CoreText

enum FontRegistrar {
    static func registerCinzelIfNeeded() {
        guard
            let url = Bundle.main.url(forResource: "Cinzel-VariableFont_wght", withExtension: "ttf")
        else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

enum EchoFont {
    static func cinzel(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Cinzel-Regular", size: size).weight(weight)
    }

    static func cinzelText(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .custom("Cinzel-Regular", size: UIFont.preferredFont(forTextStyle: uiTextStyle(for: style)).pointSize)
            .weight(weight)
    }

    private static func uiTextStyle(for style: Font.TextStyle) -> UIFont.TextStyle {
        switch style {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .caption: .caption1
        case .caption2: .caption2
        case .footnote: .footnote
        case .callout: .callout
        default: .body
        }
    }
}

enum EchoColor {
    static let backgroundTop = Color(red: 0.02, green: 0.05, blue: 0.12)
    static let backgroundBottom = Color.black
    static let panel = Color(red: 0.03, green: 0.04, blue: 0.09).opacity(0.86)
    static let panelSoft = Color.white.opacity(0.07)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.58)
    static let gold = Color(red: 1.0, green: 0.74, blue: 0.24)
    static let cyan = Color(red: 0.0, green: 0.82, blue: 0.96)
    static let purple = Color(red: 0.60, green: 0.38, blue: 1.0)
    static let red = Color(red: 1.0, green: 0.28, blue: 0.18)
    static let blue = Color(red: 0.27, green: 0.62, blue: 1.0)
}

extension Color {
    init(hex: String) {
        let cleaned = hex.replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let red = Double((value >> 16) & 0xff) / 255
        let green = Double((value >> 8) & 0xff) / 255
        let blue = Double(value & 0xff) / 255
        self.init(red: red, green: green, blue: blue)
    }
}

struct EchoBackground: View {
    var warmth: Double = 0

    var body: some View {
        LinearGradient(
            colors: [
                EchoColor.backgroundTop,
                Color(red: 0.08 + warmth * 0.08, green: 0.03 + warmth * 0.04, blue: 0.13 - warmth * 0.06),
                EchoColor.backgroundBottom
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

struct EchoHeader: View {
    let eyebrow: String
    let title: String
    var trailing: AnyView?
    var backAction: (() -> Void)?

    var body: some View {
        HStack(alignment: .top) {
            if let backAction {
                Button(action: backAction) {
                    Image(systemName: "chevron.left")
                        .font(.title3.weight(.semibold))
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                        .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(eyebrow.uppercased())
                    .font(EchoFont.cinzelText(.caption, weight: .medium))
                    .tracking(8)
                    .foregroundStyle(EchoColor.cyan)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(title)
                    .font(EchoFont.cinzelText(.title, weight: .bold))
                    .foregroundStyle(EchoColor.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
            Spacer()
            trailing
        }
    }
}

struct EchoPanel<Content: View>: View {
    var tint: Color = EchoColor.purple
    var content: Content

    init(tint: Color = EchoColor.purple, @ViewBuilder content: () -> Content) {
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(EchoColor.panel)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(tint.opacity(0.35), lineWidth: 1)
                    )
            )
    }
}

struct EchoButton: View {
    enum Role {
        case primary(Color)
        case secondary
        case destructive
    }

    let title: String
    var systemImage: String?
    var role: Role = .primary(EchoColor.gold)
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 56)
            .padding(.horizontal, 14)
            .foregroundStyle(foreground)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(foreground.opacity(isDisabled ? 0.18 : 0.7), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.55 : 1)
    }

    private var foreground: Color {
        switch role {
        case .primary(let color): color
        case .secondary: Color.white.opacity(0.72)
        case .destructive: EchoColor.red
        }
    }

    private var background: some ShapeStyle {
        LinearGradient(
            colors: [foreground.opacity(0.18), Color.white.opacity(0.05)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct EchoTextField: View {
    let title: String
    @Binding var text: String
    var axis: Axis = .vertical

    var body: some View {
        TextField(title, text: $text, axis: axis)
            .textFieldStyle(.plain)
            .font(.body)
            .foregroundStyle(.white)
            .padding(16)
            .frame(minHeight: axis == .vertical ? 92 : 52, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.black.opacity(0.25))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

struct EmptyAssetView: View {
    enum ScalingMode {
        case cover
        case contain
        case fill
    }

    let name: String
    var mode: ScalingMode = .contain

    var body: some View {
        Group {
            if let image = UIImage(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .modifier(AssetScalingModifier(mode: mode))
            } else {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
                            .foregroundStyle(Color.white.opacity(0.28))
                    )
                    .overlay(
                        Text(name)
                            .font(.caption2.monospaced())
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                            .minimumScaleFactor(0.45)
                            .foregroundStyle(Color.white.opacity(0.62))
                            .padding(8)
                    )
            }
        }
    }
}

private struct AssetScalingModifier: ViewModifier {
    let mode: EmptyAssetView.ScalingMode

    func body(content: Content) -> some View {
        switch mode {
        case .cover:
            content.scaledToFill().clipped()
        case .contain:
            content.scaledToFit()
        case .fill:
            content
        }
    }
}

struct PersonAvatar: View {
    let person: CirclePerson
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            if let data = person.photoData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle()
                    .fill(Color(hex: person.accentHex).opacity(0.16))
                Text(person.initials)
                    .font(EchoFont.cinzel(max(14, size * 0.34), weight: .bold))
                    .foregroundStyle(Color(hex: person.accentHex))
                    .minimumScaleFactor(0.5)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color(hex: person.accentHex), lineWidth: 2))
        .accessibilityLabel("\(person.name), \(person.role)")
    }
}
