import SwiftUI

struct CheatsSheet: View {
    @ObservedObject var engine: LauncherEngine
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Set<CheatOption> = []

    var body: some View {
        let t = engine.l10n
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t.cheatsTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(BasaraTheme.gold)
                Text(t.cheatsSubtitle)
                    .font(.system(size: 12))
                    .foregroundColor(BasaraTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 8) {
                ForEach(CheatOption.allCases) { cheat in
                    let isOn = Binding<Bool>(
                        get: { draft.contains(cheat) },
                        set: { newVal in
                            if newVal { draft.insert(cheat) } else { draft.remove(cheat) }
                        }
                    )
                    HStack {
                        Toggle(isOn: isOn) {
                            HStack(spacing: 6) {
                                Text(t.cheatName(cheat))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(BasaraTheme.fg)
                                Text("· by \(CheatOption.author)")
                                    .font(.system(size: 11.5))
                                    .foregroundColor(BasaraTheme.muted)
                            }
                        }
                        .toggleStyle(.checkbox)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(draft.contains(cheat) ? BasaraTheme.goldSoft : BasaraTheme.panelElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(draft.contains(cheat) ? BasaraTheme.gold.opacity(0.45) : BasaraTheme.border, lineWidth: 1)
                    )
                }
            }

            HStack {
                Text(t.cheatsSource)
                    .font(.system(size: 11.5))
                    .foregroundColor(BasaraTheme.muted)
                Spacer()
                Button(t.viewSourceButton) {
                    if let url = URL(string: CheatOption.sourceURL) {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
            }

            Divider().background(BasaraTheme.border)

            HStack {
                Button(t.clearAllButton) {
                    draft.removeAll()
                }
                .buttonStyle(BasaraSecondaryButtonStyle())

                Spacer()

                Button(t.cancelButton) { dismiss() }
                    .buttonStyle(BasaraSecondaryButtonStyle())

                Button(t.saveButton) {
                    engine.selectedCheats = draft
                    engine.saveConfiguration()
                    dismiss()
                }
                .buttonStyle(BasaraSecondaryButtonStyle(accent: true))
            }
        }
        .padding(22)
        .frame(width: 560)
        .background(BasaraTheme.panel)
        .onAppear { draft = engine.selectedCheats }
    }
}
