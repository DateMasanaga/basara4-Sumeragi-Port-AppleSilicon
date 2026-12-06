import SwiftUI

enum BasaraTheme {
    static let bg = Color(red: 0.071, green: 0.063, blue: 0.055)           // #12100E
    static let panel = Color(red: 0.110, green: 0.098, blue: 0.086)        // #1C1916
    static let panelElevated = Color(red: 0.145, green: 0.129, blue: 0.114)// #25211D
    static let border = Color(red: 0.220, green: 0.188, blue: 0.153)       // #383027
    static let fg = Color(red: 0.918, green: 0.875, blue: 0.796)           // #EADFCB
    static let muted = Color(red: 0.600, green: 0.560, blue: 0.498)        // #998F7F
    static let gold = Color(red: 0.788, green: 0.635, blue: 0.290)         // #C9A24A
    static let goldSoft = Color(red: 0.788, green: 0.635, blue: 0.290).opacity(0.18)
    static let crimson = Color(red: 0.635, green: 0.173, blue: 0.141)      // #A22C24
    static let crimsonHover = Color(red: 0.745, green: 0.220, blue: 0.180) // #BE382E
    static let rose = Color(red: 0.878, green: 0.322, blue: 0.416)         // #E0526A
    static let green = Color(red: 0.365, green: 0.735, blue: 0.455)        // #5DBB74
    static let amber = Color(red: 0.880, green: 0.640, blue: 0.240)
}

struct SectionCard<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(BasaraTheme.gold)
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(BasaraTheme.gold)
                Spacer()
            }
            content()
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(BasaraTheme.panel.opacity(0.94))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(BasaraTheme.border, lineWidth: 1)
        )
    }
}

struct BasaraPrimaryButtonStyle: ButtonStyle {
    var color: Color = BasaraTheme.crimson
    var hoverColor: Color = BasaraTheme.crimsonHover
    var isDisabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        BodyView(configuration: configuration, color: color, hoverColor: hoverColor, isDisabled: isDisabled)
    }

    private struct BodyView: View {
        let configuration: Configuration
        let color: Color
        let hoverColor: Color
        let isDisabled: Bool
        @State private var hovering = false

        var body: some View {
            configuration.label
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white.opacity(isDisabled ? 0.55 : 1.0))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            isDisabled
                            ? color.opacity(0.35)
                            : (configuration.isPressed ? color.opacity(0.85) : (hovering ? hoverColor : color))
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(Color.white.opacity(isDisabled ? 0.05 : 0.14), lineWidth: 1)
                )
                .shadow(color: isDisabled ? .clear : color.opacity(0.35), radius: 8, y: 3)
                .onHover { hovering = $0 }
                .animation(.easeOut(duration: 0.12), value: hovering)
        }
    }
}

struct BasaraSecondaryButtonStyle: ButtonStyle {
    var compact: Bool = false
    var accent: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        BodyView(configuration: configuration, compact: compact, accent: accent)
    }

    private struct BodyView: View {
        let configuration: Configuration
        let compact: Bool
        let accent: Bool
        @State private var hovering = false

        var body: some View {
            configuration.label
                .font(.system(size: compact ? 12 : 12.5, weight: .medium))
                .foregroundColor(accent ? BasaraTheme.gold : BasaraTheme.fg)
                .padding(.horizontal, compact ? 10 : 12)
                .padding(.vertical, compact ? 5.5 : 7)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            configuration.isPressed
                            ? BasaraTheme.panelElevated.opacity(0.75)
                            : (hovering ? Color(red: 0.22, green: 0.195, blue: 0.17) : BasaraTheme.panelElevated)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(accent ? BasaraTheme.gold.opacity(0.45) : BasaraTheme.border, lineWidth: 1)
                )
                .onHover { hovering = $0 }
                .animation(.easeOut(duration: 0.10), value: hovering)
        }
    }
}

struct SettingBadge: View {
    let text: String
    var color: Color = BasaraTheme.gold

    var body: some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(
                Capsule()
                    .fill(color.opacity(0.16))
            )
            .overlay(
                Capsule()
                    .stroke(color.opacity(0.35), lineWidth: 0.75)
            )
    }
}
