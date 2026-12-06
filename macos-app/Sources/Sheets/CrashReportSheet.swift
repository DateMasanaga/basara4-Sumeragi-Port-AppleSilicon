import SwiftUI

struct CrashReportSheet: View {
    @ObservedObject var engine: LauncherEngine
    let report: CrashReportData
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let t = engine.l10n
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(BasaraTheme.crimsonHover)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.crashHeadline(report.exitHex))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(BasaraTheme.fg)
                    Text(t.crashHelpText)
                        .font(.system(size: 12))
                        .foregroundColor(BasaraTheme.muted)
                }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !report.hints.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(report.hints, id: \.self) { hint in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "lightbulb.fill")
                                        .foregroundColor(BasaraTheme.gold)
                                        .padding(.top, 2)
                                    Text(hint)
                                        .font(.system(size: 12.5, weight: .medium))
                                        .foregroundColor(BasaraTheme.fg)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(BasaraTheme.goldSoft))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(BasaraTheme.gold.opacity(0.45), lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(t.detectedErrorsHeading)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(BasaraTheme.gold)
                        ForEach(report.detectedErrors, id: \.self) { err in
                            Text("• \(err)")
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundColor(BasaraTheme.fg)
                                .textSelection(.enabled)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(t.logTailHeading)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(BasaraTheme.gold)
                        Text(report.tailLines.isEmpty ? "(empty)" : report.tailLines)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(BasaraTheme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 7).fill(BasaraTheme.bg))
                            .textSelection(.enabled)
                    }
                }
            }
            .frame(height: 330)

            Divider().background(BasaraTheme.border)

            HStack {
                Button(t.openRunLogButton) { engine.openRunLog() }
                    .buttonStyle(BasaraSecondaryButtonStyle())

                Spacer()

                Button(t.saveReportButton) {
                    engine.saveDiagnosticReport()
                }
                .buttonStyle(BasaraSecondaryButtonStyle(accent: true))

                Button(t.closeButton) { dismiss() }
                    .buttonStyle(BasaraSecondaryButtonStyle())
            }
        }
        .padding(22)
        .frame(width: 680)
        .background(BasaraTheme.panel)
    }
}
