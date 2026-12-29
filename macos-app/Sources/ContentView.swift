import SwiftUI

struct ContentView: View {
    @ObservedObject var engine: LauncherEngine

    @State private var showCheats = false
    @State private var showDlc = false
    @State private var showPatches = false
    @State private var showKeymap = false
    @State private var showImport = false
    @State private var showCredits = false
    @State private var showWavConfirm = false
    @State private var showRebuildConfirm = false

    var body: some View {
        let t = engine.l10n
        HStack(spacing: 16) {
            leftSidebar(t: t)
                .frame(width: 284)

            rightSettings(t: t)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            GeometryReader { proxy in
                ZStack {
                    BasaraTheme.bg
                    if let bg = engine.backdropImage {
                        Image(nsImage: bg)
                            .resizable()
                            .scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                            .blur(radius: 18)
                            .opacity(0.22)
                        LinearGradient(
                            colors: [BasaraTheme.bg.opacity(0.55), BasaraTheme.bg.opacity(0.92)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .ignoresSafeArea()
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showCheats) { CheatsSheet(engine: engine) }
        .sheet(isPresented: $showDlc) { DlcSheet(engine: engine) }
        .sheet(isPresented: $showPatches) { PatchesSheet(engine: engine) }
        .sheet(isPresented: $showKeymap) { KeymapSheet(engine: engine) }
        .sheet(isPresented: $showImport) { ImportDataSheet(engine: engine) }
        .sheet(isPresented: $showCredits) { CreditsSheet(engine: engine) }
        .sheet(item: $engine.activeCrashReport) { report in
            CrashReportSheet(engine: engine, report: report)
        }
        .alert(engine.alertTitle, isPresented: $engine.showAlert) {
            Button(t.alertOk, role: .cancel) {}
        } message: {
            Text(engine.alertMessage)
        }
        .alert(t.alertWavTitle, isPresented: $showWavConfirm) {
            Button(t.cancelButton, role: .cancel) {
                engine.wavCaptureEnabled = false
            }
            Button(t.alertEnable, role: .destructive) {
                engine.wavCaptureEnabled = true
                engine.tracerEnabled = true
            }
        } message: {
            Text(t.alertWavMessage)
        }
        .alert(t.alertRebuildConfirmTitle, isPresented: $showRebuildConfirm) {
            Button(t.cancelButton, role: .cancel) {}
            Button(t.alertRebuildAction, role: .destructive) {
                engine.clearPreparedImageCache()
            }
        } message: {
            Text(t.alertRebuildConfirmMsg)
        }
        .onAppear {
            engine.updateWindowTitle()
        }
    }

    // MARK: - Left Hero Sidebar
    @ViewBuilder
    private func leftSidebar(t: L10n) -> some View {
        VStack(spacing: 14) {
            // Cover art
            Group {
                if let cover = engine.coverImage {
                    Image(nsImage: cover)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        BasaraTheme.panelElevated
                        Image(systemName: "flame.fill")
                            .font(.system(size: 48))
                            .foregroundColor(BasaraTheme.gold)
                    }
                }
            }
            .frame(width: 200, height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(BasaraTheme.gold.opacity(0.45), lineWidth: 1.2)
            )
            .shadow(color: .black.opacity(0.55), radius: 12, y: 5)

            // Title & Version badges
            VStack(spacing: 4) {
                Text(t.heroTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(BasaraTheme.gold)
                    .multilineTextAlignment(.center)
                Text(t.heroSubtitle)
                    .font(.system(size: 11.5))
                    .foregroundColor(BasaraTheme.fg.opacity(0.85))
                    .multilineTextAlignment(.center)
                HStack(spacing: 6) {
                    SettingBadge(text: engine.gameTitleId, color: BasaraTheme.muted)
                    if !engine.gameAppVer.isEmpty {
                        SettingBadge(text: "v\(engine.gameAppVer)", color: BasaraTheme.gold)
                    }
                }
                .padding(.top, 2)
            }

            // Status box
            HStack(alignment: .top, spacing: 8) {
                if engine.isPreparing {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.85)
                } else {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 8, height: 8)
                        .padding(.top, 4)
                }
                Text(engine.statusMessage)
                    .font(.system(size: 11.5))
                    .foregroundColor(statusTextColor)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 8).fill(BasaraTheme.bg.opacity(0.8)))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(BasaraTheme.border, lineWidth: 1))

            // Primary Play & Stop buttons
            VStack(spacing: 8) {
                Button {
                    engine.playGame()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: engine.isPreparing ? "gearshape.2.fill" : "play.fill")
                        Text(engine.isPreparing ? t.preparingButton : t.playButton)
                    }
                }
                .buttonStyle(BasaraPrimaryButtonStyle(isDisabled: engine.isPreparing || engine.isRunning))
                .disabled(engine.isPreparing || engine.isRunning)

                Button {
                    engine.stopGame()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: engine.closeRequested ? "xmark.octagon.fill" : "stop.fill")
                        Text(engine.closeRequested ? t.forceStopButton : t.stopButton)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(BasaraSecondaryButtonStyle(accent: engine.closeRequested))
                .disabled(!engine.isRunning)
                .opacity(engine.isRunning ? 1.0 : 0.45)
            }

            Spacer(minLength: 4)

            // Instant Language Switcher (English / 简体中文 / 繁體中文)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "globe")
                        .font(.system(size: 11))
                        .foregroundColor(BasaraTheme.gold)
                    Text(t.languageLabel)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(BasaraTheme.muted)
                }
                Picker("", selection: $engine.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            // Secondary actions
            HStack(spacing: 8) {
                Button {
                    showImport = true
                } label: {
                    Text(t.importDataButton)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BasaraSecondaryButtonStyle(compact: true))

                Button {
                    showCredits = true
                } label: {
                    Text(t.creditsButton)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
            }

            // Branding footer
            VStack(spacing: 2) {
                Text(t.brandFooter)
                    .font(.system(size: 11, weight: .bold, design: .serif))
                    .foregroundColor(BasaraTheme.gold)
                Text(t.brandAuthor)
                    .font(.system(size: 10.5))
                    .foregroundColor(BasaraTheme.rose.opacity(0.9))
                Text("v\(LauncherEngine.version)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(BasaraTheme.muted)
            }
            .padding(.top, 2)
        }
        .padding(18)
        .frame(maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(BasaraTheme.panel.opacity(0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(BasaraTheme.border, lineWidth: 1)
        )
    }

    private var statusDotColor: Color {
        switch engine.statusTone {
        case .normal: return BasaraTheme.muted
        case .active: return BasaraTheme.gold
        case .success: return BasaraTheme.green
        case .warning: return BasaraTheme.amber
        case .error: return BasaraTheme.crimsonHover
        }
    }

    private var statusTextColor: Color {
        switch engine.statusTone {
        case .error: return Color(red: 1.0, green: 0.62, blue: 0.58)
        case .success: return BasaraTheme.fg
        default: return BasaraTheme.fg.opacity(0.88)
        }
    }

    // MARK: - Right Scrollable Settings
    @ViewBuilder
    private func rightSettings(t: L10n) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                gameSection(t: t)
                graphicsSection(t: t)
                inputAndFilesSection(t: t)
            }
            .padding(.trailing, 4)
        }
    }

    @ViewBuilder
    private func gameSection(t: L10n) -> some View {
        SectionCard(title: t.sectionGame, systemImage: "opticaldiscdrive.fill") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text(t.gameFolderLabel)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(BasaraTheme.fg)
                        .frame(width: 96, alignment: .leading)

                    TextField(t.gameFolderPlaceholder, text: $engine.gamePath)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(BasaraTheme.fg)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6.5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(BasaraTheme.bg))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(BasaraTheme.border, lineWidth: 1))

                    Button(t.browseButton) {
                        engine.browseGameFolder()
                    }
                    .buttonStyle(BasaraSecondaryButtonStyle())
                }

                // Image status indicator
                HStack(spacing: 6) {
                    Spacer().frame(width: 106)
                    Image(systemName: imageStateIcon)
                        .font(.system(size: 11.5))
                        .foregroundColor(imageStateColor)
                    Text(imageStateText(t: t))
                        .font(.system(size: 11.5))
                        .foregroundColor(imageStateColor)
                }

                // Add-ons row
                HStack(spacing: 10) {
                    Text(t.addonsLabel)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(BasaraTheme.fg)
                        .frame(width: 96, alignment: .leading)

                    Button {
                        showCheats = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                            Text(t.cheatsButton)
                            if !engine.selectedCheats.isEmpty {
                                SettingBadge(text: t.cheatsActiveBadge(engine.selectedCheats.count), color: BasaraTheme.gold)
                            }
                        }
                    }
                    .buttonStyle(BasaraSecondaryButtonStyle())

                    Button {
                        showDlc = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "shippingbox.fill")
                            Text(t.dlcButton)
                            let readyDlc = engine.dlcRecords.filter(\.isValid).count
                            if readyDlc > 0 {
                                SettingBadge(text: t.dlcReadyBadge(readyDlc), color: BasaraTheme.green)
                            }
                        }
                    }
                    .buttonStyle(BasaraSecondaryButtonStyle())

                    Button {
                        showPatches = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "doc.zipper")
                            Text(t.patchesButton)
                            let enabledPatches = engine.patchRecords.filter { $0.valid && $0.enabled }.count
                            if enabledPatches > 0 {
                                SettingBadge(text: t.patchesActiveBadge(enabledPatches), color: BasaraTheme.gold)
                            }
                        }
                    }
                    .buttonStyle(BasaraSecondaryButtonStyle())

                    Spacer()

                    if engine.imageState == .ready {
                        Button(t.rebuildImageButton) {
                            showRebuildConfirm = true
                        }
                        .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                        .disabled(engine.isPreparing || engine.isRunning)
                    }
                }
            }
        }
    }

    private var imageStateIcon: String {
        switch engine.imageState {
        case .ready: return "checkmark.circle.fill"
        case .needsPrepare: return "clock.arrow.circlepath"
        case .missingEboot: return "exclamationmark.circle.fill"
        }
    }

    private var imageStateColor: Color {
        switch engine.imageState {
        case .ready: return BasaraTheme.green
        case .needsPrepare: return BasaraTheme.amber
        case .missingEboot: return BasaraTheme.muted
        }
    }

    private func imageStateText(t: L10n) -> String {
        switch engine.imageState {
        case .ready: return t.imageReadyText
        case .needsPrepare: return t.imageWillBuildText
        case .missingEboot: return t.imageMissingEboot
        }
    }

    @ViewBuilder
    private func graphicsSection(t: L10n) -> some View {
        SectionCard(title: t.sectionGraphics, systemImage: "display") {
            VStack(alignment: .leading, spacing: 12) {
                // Display mode
                HStack(spacing: 10) {
                    Text(t.displayModeLabel)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(BasaraTheme.fg)
                        .frame(width: 112, alignment: .leading)

                    Picker("", selection: $engine.displayMode) {
                        ForEach(DisplayMode.allCases) { mode in
                            Text(t.displayModeName(mode)).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(maxWidth: 380)
                }

                // GPU backend pill
                HStack(spacing: 10) {
                    Text(t.gpuLabel)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(BasaraTheme.fg)
                        .frame(width: 112, alignment: .leading)

                    HStack(spacing: 6) {
                        Image(systemName: "cpu")
                            .foregroundColor(BasaraTheme.gold)
                        Text(t.gpuAppleDesc)
                            .font(.system(size: 12))
                            .foregroundColor(BasaraTheme.fg.opacity(0.9))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5.5)
                    .background(RoundedRectangle(cornerRadius: 7).fill(BasaraTheme.bg))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(BasaraTheme.border, lineWidth: 1))
                }

                // 2x2 Options Grid
                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 10) {
                    GridRow {
                        labeledPicker(label: t.resolutionLabel, selection: $engine.resolution) {
                            ForEach(ResolutionPreset.allCases) { preset in
                                Text(t.resolutionName(preset)).tag(preset)
                            }
                        }
                        labeledPicker(label: t.upscalingLabel, selection: $engine.upscaler) {
                            ForEach(UpscalerMode.allCases) { mode in
                                Text(t.upscalerName(mode)).tag(mode)
                            }
                        }
                    }
                    GridRow {
                        labeledPicker(label: t.frameLimitLabel, selection: $engine.fpsLimit) {
                            ForEach(FpsLimit.allCases) { limit in
                                Text(t.fpsLimitName(limit)).tag(limit)
                            }
                        }
                        labeledPicker(label: t.anisotropyLabel, selection: $engine.anisotropy) {
                            ForEach(AnisotropyLevel.allCases) { level in
                                Text(t.anisotropyName(level)).tag(level)
                            }
                        }
                    }
                }

                // Checkboxes
                HStack(spacing: 20) {
                    Toggle(t.vsyncToggle, isOn: $engine.vsync)
                        .toggleStyle(.checkbox)
                    Toggle(t.rcasToggle, isOn: $engine.rcas)
                        .toggleStyle(.checkbox)
                    Spacer()
                }
                .font(.system(size: 12.5))
                .foregroundColor(BasaraTheme.fg)

                Divider().background(BasaraTheme.border.opacity(0.7))

                // Tracer & Diagnostics bar
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 14) {
                        Toggle(t.tracerToggle, isOn: $engine.tracerEnabled)
                            .toggleStyle(.checkbox)

                        Toggle(t.wavToggle, isOn: Binding(
                            get: { engine.wavCaptureEnabled },
                            set: { newVal in
                                if newVal {
                                    showWavConfirm = true
                                } else {
                                    engine.wavCaptureEnabled = false
                                }
                            }
                        ))
                        .toggleStyle(.checkbox)
                    }
                    .font(.system(size: 12))
                    .foregroundColor(BasaraTheme.fg)

                    HStack(spacing: 8) {
                        Button(t.saveReportButton) { engine.saveDiagnosticReport() }
                            .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                        Button(t.openRenderLogButton) { engine.openRenderLog() }
                            .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                        Text(t.tracerHint)
                            .font(.system(size: 11))
                            .foregroundColor(BasaraTheme.muted)
                            .lineLimit(2)
                    }
                }

                Text(t.graphicsTips)
                    .font(.system(size: 11.5))
                    .foregroundColor(BasaraTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
        }
    }

    @ViewBuilder
    private func labeledPicker<T: Hashable, Content: View>(
        label: String,
        selection: Binding<T>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(BasaraTheme.muted)
            Picker("", selection: selection) {
                content()
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func inputAndFilesSection(t: L10n) -> some View {
        SectionCard(title: t.sectionInput, systemImage: "gamecontroller.fill") {
            VStack(alignment: .leading, spacing: 12) {
                // Input Mode selector
                VStack(alignment: .leading, spacing: 6) {
                    Text(t.inputModeLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(BasaraTheme.muted)
                    HStack(spacing: 10) {
                        inputModeCard(
                            mode: .controller,
                            icon: "gamecontroller.fill",
                            title: t.inputControllerTitle
                        )
                        inputModeCard(
                            mode: .kbmCoop,
                            icon: "keyboard.fill",
                            title: t.inputKbmCoopTitle
                        )
                    }
                }

                HStack(spacing: 8) {
                    Button {
                        showKeymap = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "keyboard")
                            Text(t.keymapButton)
                        }
                    }
                    .buttonStyle(BasaraSecondaryButtonStyle())

                    if engine.hasCustomPadMapping {
                        Button(t.resetPadMapButton) {
                            engine.resetCustomPadMapping()
                        }
                        .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                    }
                    Spacer()
                }

                Text(engine.hasCustomPadMapping ? t.padStatusCustom : t.padStatusDefault)
                    .font(.system(size: 11.5))
                    .foregroundColor(BasaraTheme.muted)

                Divider().background(BasaraTheme.border.opacity(0.7))

                // Quick Folder / Log shortcuts
                HStack(spacing: 8) {
                    Button(t.openRunLogButton) { engine.openRunLog() }
                        .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                    Button(t.openAudioLogButton) { engine.openAudioLog() }
                        .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                    Button(t.openCapturesButton) { engine.openCapturesFolder() }
                        .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                    Button(t.openSavesButton) { engine.openSavesFolder() }
                        .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                    Button(t.openDataDirButton) { engine.openAppDataFolder() }
                        .buttonStyle(BasaraSecondaryButtonStyle(compact: true))
                    Spacer()
                }
            }
        }
    }

    @ViewBuilder
    private func inputModeCard(mode: InputMode, icon: String, title: String) -> some View {
        let selected = (engine.inputMode == mode)
        Button {
            engine.inputMode = mode
            engine.saveConfiguration()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(selected ? BasaraTheme.gold : BasaraTheme.muted)
                Text(title)
                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
                    .foregroundColor(selected ? BasaraTheme.fg : BasaraTheme.muted)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? BasaraTheme.goldSoft : BasaraTheme.bg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(selected ? BasaraTheme.gold.opacity(0.65) : BasaraTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
