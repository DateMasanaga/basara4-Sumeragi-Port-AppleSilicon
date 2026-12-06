import SwiftUI

struct CreditsSheet: View {
    @ObservedObject var engine: LauncherEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let t = engine.l10n
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(t.creditsTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(BasaraTheme.gold)
                Spacer()
                Text("v\(LauncherEngine.version)")
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundColor(BasaraTheme.muted)
            }

            HStack(spacing: 8) {
                Text(t.creditsLinksHeading)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(BasaraTheme.muted)
                Spacer()
                Button("Discord") {
                    if let u = URL(string: "https://discord.gg/UBZc57bBMa") { NSWorkspace.shared.open(u) }
                }
                .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                Button("GitHub (Upstream)") {
                    if let u = URL(string: "https://github.com/razzconnect/basara4-native-pc") { NSWorkspace.shared.open(u) }
                }
                .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                Button(t.supportAuthorButton) {
                    if let u = URL(string: "https://sociabuzz.com/razzgame/tribe") { NSWorkspace.shared.open(u) }
                }
                .buttonStyle(BasaraSecondaryButtonStyle(compact: true, accent: true))
            }

            ScrollView {
                Text(engine.loadNoticeText())
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundColor(BasaraTheme.fg)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .textSelection(.enabled)
            }
            .frame(height: 360)
            .background(RoundedRectangle(cornerRadius: 9).fill(BasaraTheme.bg))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(BasaraTheme.border, lineWidth: 1))

            HStack {
                Spacer()
                Button(t.closeButton) { dismiss() }
                    .buttonStyle(BasaraSecondaryButtonStyle(accent: true))
            }
        }
        .padding(22)
        .frame(width: 680)
        .background(BasaraTheme.panel)
    }
}
