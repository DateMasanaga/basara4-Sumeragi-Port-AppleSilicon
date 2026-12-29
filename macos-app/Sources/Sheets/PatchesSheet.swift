import SwiftUI

struct PatchesSheet: View {
    @ObservedObject var engine: LauncherEngine
    @Environment(\.dismiss) private var dismiss

    @State private var pendingRemove: PatchRecord? = nil

    var body: some View {
        let t = engine.l10n
        let enabledCount = engine.patchRecords.filter { $0.valid && $0.enabled }.count
        let invalidCount = engine.patchRecords.filter { !$0.valid }.count

        VStack(alignment: .leading, spacing: 14) {
            Text(t.patchesTitle)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(BasaraTheme.gold)

            HStack(spacing: 8) {
                Text(t.patchesFolderLabel)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(BasaraTheme.muted)
                Text(engine.activePatchesDir.path)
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
                    Text(t.patchesColOn).frame(width: 40, alignment: .center)
                    Text(t.patchesColName).frame(maxWidth: .infinity, alignment: .leading)
                    Text(t.patchesColVer).frame(width: 58, alignment: .center)
                    Text(t.patchesColFiles).frame(width: 56, alignment: .trailing)
                    Text(t.patchesColEboot).frame(width: 96, alignment: .center)
                    Text(t.patchesColStatus).frame(width: 130, alignment: .trailing)
                    Spacer().frame(width: 28)
                }
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(BasaraTheme.gold)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(BasaraTheme.panelElevated)

                Divider().background(BasaraTheme.border)

                if engine.patchRecords.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "doc.zipper")
                            .font(.system(size: 28))
                            .foregroundColor(BasaraTheme.muted.opacity(0.6))
                        Text(t.patchesEmpty)
                            .font(.system(size: 12.5))
                            .foregroundColor(BasaraTheme.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 520)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(24)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(engine.patchRecords) { rec in
                                HStack(spacing: 8) {
                                    Toggle("", isOn: Binding(
                                        get: { rec.valid && rec.enabled },
                                        set: { _ in engine.togglePatch(rec) }
                                    ))
                                    .toggleStyle(.checkbox)
                                    .labelsHidden()
                                    .disabled(!rec.valid || engine.isImportingPatch)
                                    .frame(width: 40, alignment: .center)

                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(rec.title)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(BasaraTheme.fg)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                        if rec.title != rec.folderName {
                                            Text(rec.folderName)
                                                .font(.system(size: 10.5, design: .monospaced))
                                                .foregroundColor(BasaraTheme.muted)
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    Text(rec.appVer.isEmpty ? "—" : rec.appVer)
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundColor(BasaraTheme.gold)
                                        .frame(width: 58, alignment: .center)

                                    Text("\(rec.fileCount)")
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundColor(BasaraTheme.muted)
                                        .frame(width: 56, alignment: .trailing)

                                    Text(rec.hasEboot ? t.patchesEbootYes : t.patchesEbootNo)
                                        .font(.system(size: 11))
                                        .foregroundColor(rec.hasEboot ? BasaraTheme.gold : BasaraTheme.muted)
                                        .frame(width: 96, alignment: .center)

                                    Group {
                                        if !rec.valid {
                                            Text(rec.error)
                                                .font(.system(size: 11))
                                                .foregroundColor(BasaraTheme.amber)
                                                .lineLimit(1)
                                                .help(rec.error)
                                        } else if rec.enabled {
                                            SettingBadge(text: t.patchesStatusEnabled, color: BasaraTheme.green)
                                        } else {
                                            SettingBadge(text: t.patchesStatusDisabled, color: BasaraTheme.muted)
                                        }
                                    }
                                    .frame(width: 130, alignment: .trailing)

                                    Button {
                                        pendingRemove = rec
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11.5))
                                            .foregroundColor(BasaraTheme.muted)
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(engine.isImportingPatch)
                                    .help(t.patchesRemoveButton)
                                    .frame(width: 28, alignment: .center)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                Divider().background(BasaraTheme.border.opacity(0.45))
                            }
                        }
                    }
                }
            }
            .frame(height: 300)
            .background(BasaraTheme.bg)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(BasaraTheme.border, lineWidth: 1)
            )

            if engine.isImportingPatch {
                VStack(alignment: .leading, spacing: 5) {
                    ProgressView(value: engine.patchImportProgress, total: 100)
                        .tint(BasaraTheme.gold)
                    Text(engine.patchImportStatus)
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(BasaraTheme.gold)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            } else {
                Text(
                    engine.patchRecords.isEmpty
                        ? t.patchesEmpty
                        : t.patchesSummary(enabled: enabledCount, total: engine.patchRecords.count, invalid: invalidCount)
                )
                .font(.system(size: 12))
                .foregroundColor(BasaraTheme.muted)
            }

            HStack(spacing: 8) {
                Button(t.patchesImportPkgButton) { engine.importPkgPatch() }
                    .buttonStyle(BasaraSecondaryButtonStyle(accent: true))
                    .disabled(engine.isImportingPatch)

                Button(t.patchesImportFolderButton) { engine.importPatchFolder() }
                    .buttonStyle(BasaraSecondaryButtonStyle())
                    .disabled(engine.isImportingPatch)

                Button(t.dlcOpenFolder) { engine.openPatchesFolder() }
                    .buttonStyle(BasaraSecondaryButtonStyle())
                    .disabled(engine.isImportingPatch)

                Button(t.dlcRefresh) { engine.refreshPatchRecords() }
                    .buttonStyle(BasaraSecondaryButtonStyle())
                    .disabled(engine.isImportingPatch)

                Spacer()

                Button(t.closeButton) { dismiss() }
                    .buttonStyle(BasaraSecondaryButtonStyle())
                    .disabled(engine.isImportingPatch)
            }
        }
        .padding(22)
        .frame(width: 820)
        .background(BasaraTheme.panel)
        .onAppear { engine.refreshPatchRecords() }
        .alert(
            t.patchesConfirmRemoveTitle,
            isPresented: Binding(
                get: { pendingRemove != nil },
                set: { if !$0 { pendingRemove = nil } }
            ),
            presenting: pendingRemove
        ) { rec in
            Button(t.cancelButton, role: .cancel) { pendingRemove = nil }
            Button(t.patchesRemoveButton, role: .destructive) {
                engine.removePatch(rec)
                pendingRemove = nil
            }
        } message: { rec in
            Text(t.patchesConfirmRemoveMsg(rec.title))
        }
    }
}
