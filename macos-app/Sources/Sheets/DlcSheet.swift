import SwiftUI

struct DlcSheet: View {
    @ObservedObject var engine: LauncherEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let t = engine.l10n
        let readyCount = engine.dlcRecords.filter(\.isValid).count
        let invalidCount = engine.dlcRecords.count - readyCount

        VStack(alignment: .leading, spacing: 14) {
            Text(t.dlcTitle)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(BasaraTheme.gold)

            HStack(spacing: 8) {
                Text(t.dlcFolderLabel)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(BasaraTheme.muted)
                Text(engine.dlcDirPath.isEmpty ? engine.defaultDlcDir.path : engine.dlcDirPath)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(BasaraTheme.fg)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(BasaraTheme.bg)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(BasaraTheme.border, lineWidth: 1)
                    )
            }

            // Table Header + Rows
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text(t.dlcColFolder).frame(width: 155, alignment: .leading)
                    Text(t.dlcColTitle).frame(maxWidth: .infinity, alignment: .leading)
                    Text(t.dlcColContentId).frame(width: 245, alignment: .leading)
                    Text(t.dlcColStatus).frame(width: 95, alignment: .trailing)
                }
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(BasaraTheme.gold)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(BasaraTheme.panelElevated)

                Divider().background(BasaraTheme.border)

                if engine.dlcRecords.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "shippingbox")
                            .font(.system(size: 28))
                            .foregroundColor(BasaraTheme.muted.opacity(0.6))
                        Text(t.dlcEmpty)
                            .font(.system(size: 12.5))
                            .foregroundColor(BasaraTheme.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 460)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(24)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(engine.dlcRecords) { rec in
                                HStack(spacing: 8) {
                                    Text(rec.folderName)
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundColor(BasaraTheme.fg)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                        .frame(width: 155, alignment: .leading)

                                    Text(rec.title.isEmpty ? "—" : rec.title)
                                        .font(.system(size: 12))
                                        .foregroundColor(BasaraTheme.fg)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                    Text(rec.contentId.isEmpty ? "—" : rec.contentId)
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(BasaraTheme.muted)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                        .frame(width: 245, alignment: .leading)

                                    Group {
                                        if let err = rec.error {
                                            Text(err)
                                                .font(.system(size: 11))
                                                .foregroundColor(BasaraTheme.amber)
                                                .lineLimit(1)
                                                .help(err)
                                        } else {
                                            SettingBadge(text: t.dlcStatusReady, color: BasaraTheme.green)
                                        }
                                    }
                                    .frame(width: 95, alignment: .trailing)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                Divider().background(BasaraTheme.border.opacity(0.45))
                            }
                        }
                    }
                }
            }
            .frame(height: 310)
            .background(BasaraTheme.bg)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(BasaraTheme.border, lineWidth: 1)
            )

            Text(engine.dlcRecords.isEmpty ? t.dlcEmpty : t.dlcSummary(ready: readyCount, invalid: invalidCount))
                .font(.system(size: 12))
                .foregroundColor(BasaraTheme.muted)

            HStack(spacing: 8) {
                Button(t.dlcChooseFolder) { engine.browseDlcFolder() }
                    .buttonStyle(BasaraSecondaryButtonStyle())
                Button(t.dlcOpenFolder) { engine.openDlcFolder() }
                    .buttonStyle(BasaraSecondaryButtonStyle())
                Button(t.dlcRefresh) { engine.refreshDlcRecords() }
                    .buttonStyle(BasaraSecondaryButtonStyle())
                Spacer()
                Button(t.closeButton) { dismiss() }
                    .buttonStyle(BasaraSecondaryButtonStyle(accent: true))
            }
        }
        .padding(22)
        .frame(width: 780)
        .background(BasaraTheme.panel)
        .onAppear { engine.refreshDlcRecords() }
    }
}
