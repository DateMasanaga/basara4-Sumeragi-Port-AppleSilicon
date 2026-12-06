import AppKit
import SwiftUI

struct ImportDataSheet: View {
    @ObservedObject var engine: LauncherEngine
    @Environment(\.dismiss) private var dismiss

    @State private var sourcePath: String = ""
    @State private var importConfig: Bool = true
    @State private var importSaves: Bool = true
    @State private var dlcMode: ImportOptions.DlcImportMode = .reference
    @State private var importOut: Bool = true
    @State private var inspection = ImportInspection(hasConfig: false, hasSaves: false, hasDlc: false, dlcCount: 0, hasOut: false)

    var body: some View {
        let t = engine.l10n
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t.importTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(BasaraTheme.gold)
                Text(t.importSubtitle)
                    .font(.system(size: 12))
                    .foregroundColor(BasaraTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                Text(t.importSourceLabel)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(BasaraTheme.fg)
                TextField("", text: $sourcePath)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, design: .monospaced))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 7).fill(BasaraTheme.bg))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(BasaraTheme.border, lineWidth: 1))
                    .onChange(of: sourcePath) { reinspect() }

                Button(t.browseButton) {
                    let panel = NSOpenPanel()
                    panel.canChooseFiles = false
                    panel.canChooseDirectories = true
                    panel.allowsMultipleSelection = false
                    if !sourcePath.isEmpty {
                        panel.directoryURL = URL(fileURLWithPath: sourcePath)
                    }
                    if panel.runModal() == .OK, let url = panel.url {
                        sourcePath = url.path
                        reinspect()
                    }
                }
                .buttonStyle(BasaraSecondaryButtonStyle())
            }

            if !inspection.hasAnything {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(BasaraTheme.amber)
                    Text(t.importNothingDetected)
                        .font(.system(size: 12))
                        .foregroundColor(BasaraTheme.muted)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(BasaraTheme.bg))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(BasaraTheme.border, lineWidth: 1))
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    if inspection.hasConfig {
                        Toggle(t.importOptConfig, isOn: $importConfig)
                            .toggleStyle(.checkbox)
                            .foregroundColor(BasaraTheme.fg)
                    }
                    if inspection.hasSaves {
                        Toggle(t.importOptSaves, isOn: $importSaves)
                            .toggleStyle(.checkbox)
                            .foregroundColor(BasaraTheme.fg)
                    }
                    if inspection.hasOut {
                        Toggle(t.importOptOut, isOn: $importOut)
                            .toggleStyle(.checkbox)
                            .foregroundColor(BasaraTheme.fg)
                    }
                    if inspection.hasDlc {
                        Divider().background(BasaraTheme.border)
                        HStack {
                            Text("DLC")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(BasaraTheme.gold)
                            SettingBadge(text: t.dlcReadyBadge(inspection.dlcCount), color: BasaraTheme.green)
                        }
                        Picker("", selection: $dlcMode) {
                            Text(t.importOptDlcLink).tag(ImportOptions.DlcImportMode.reference)
                            Text(t.importOptDlcCopy).tag(ImportOptions.DlcImportMode.copy)
                            Text(t.t("Skip DLC", "暂不导入 DLC", "暫不匯入 DLC")).tag(ImportOptions.DlcImportMode.none)
                        }
                        .pickerStyle(.radioGroup)
                        .labelsHidden()
                        .foregroundColor(BasaraTheme.fg)
                    }
                }
                .font(.system(size: 12.5))
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 9).fill(BasaraTheme.bg))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(BasaraTheme.border, lineWidth: 1))
            }

            Divider().background(BasaraTheme.border)

            HStack {
                Spacer()
                Button(t.cancelButton) { dismiss() }
                    .buttonStyle(BasaraSecondaryButtonStyle())

                Button(t.importStartButton) {
                    let opts = ImportOptions(
                        sourceURL: URL(fileURLWithPath: sourcePath),
                        importConfig: inspection.hasConfig && importConfig,
                        importSaves: inspection.hasSaves && importSaves,
                        importDlcMode: inspection.hasDlc ? dlcMode : .none,
                        importOutImage: inspection.hasOut && importOut
                    )
                    let msg = engine.performImport(opts)
                    dismiss()
                    engine.presentAlert(title: t.alertImportDoneTitle, message: msg)
                }
                .buttonStyle(BasaraSecondaryButtonStyle(accent: true))
                .disabled(!inspection.hasAnything)
            }
        }
        .padding(22)
        .frame(width: 600)
        .background(BasaraTheme.panel)
        .onAppear {
            reinspect()
        }
    }

    private func reinspect() {
        let trimmed = sourcePath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            inspection = ImportInspection(hasConfig: false, hasSaves: false, hasDlc: false, dlcCount: 0, hasOut: false)
            return
        }
        inspection = engine.inspectImportSource(URL(fileURLWithPath: trimmed))
    }
}
