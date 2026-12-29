import AppKit
import CryptoKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum ImageState {
    case missingEboot
    case ready
    case needsPrepare
}

enum StatusTone {
    case normal
    case active
    case success
    case warning
    case error
}

struct ImportOptions {
    var sourceURL: URL
    var importConfig: Bool = true
    var importSaves: Bool = true
    var importDlcMode: DlcImportMode = .reference
    var importOutImage: Bool = true

    enum DlcImportMode: String, CaseIterable, Identifiable {
        case none
        case reference
        case copy
        var id: String { rawValue }
    }
}

struct ImportInspection {
    let hasConfig: Bool
    let hasSaves: Bool
    let hasDlc: Bool
    let dlcCount: Int
    let hasOut: Bool

    var hasAnything: Bool { hasConfig || hasSaves || hasDlc || hasOut }
}

@MainActor
final class LauncherEngine: ObservableObject {
    static let version = "1.0.3"
    static let appSupportName = "Sengoku Basara 4 Sumeragi"

    // MARK: - Published UI State
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "Basara4Language")
            persistConfigQuietly()
            updateWindowTitle()
            refreshStaticStatusIfIdle()
        }
    }

    @Published var gamePath: String = "" {
        didSet {
            refreshGameMetadataAndArt()
            refreshImageState()
        }
    }
    @Published var dlcDirPath: String = "" {
        didSet { refreshDlcRecords() }
    }
    @Published var patchesDirPath: String = "" {
        didSet { refreshPatchRecords() }
    }
    @Published var disabledPatches: Set<String> = []
    @Published var displayMode: DisplayMode = .windowed
    @Published var resolution: ResolutionPreset = .p720
    @Published var fpsLimit: FpsLimit = .fps60
    @Published var upscaler: UpscalerMode = .off
    @Published var anisotropy: AnisotropyLevel = .x2
    @Published var vsync: Bool = true
    @Published var rcas: Bool = false
    @Published var tracerEnabled: Bool = false {
        didSet {
            if !tracerEnabled { wavCaptureEnabled = false }
        }
    }
    @Published var wavCaptureEnabled: Bool = false
    @Published var inputMode: InputMode = .controller
    @Published var selectedCheats: Set<CheatOption> = []
    @Published var keymap: [String: String] = [:]
    @Published var mouseCamera: Bool = true
    @Published var mouseSensitivity: Int = 100

    @Published var statusMessage: String = ""
    @Published var statusTone: StatusTone = .normal
    @Published var imageState: ImageState = .missingEboot
    @Published var gameTitleId: String = "CUSA01159"
    @Published var gameAppVer: String = ""
    @Published var coverImage: NSImage? = nil
    @Published var backdropImage: NSImage? = nil
    @Published var dlcRecords: [DlcRecord] = []
    @Published var patchRecords: [PatchRecord] = []
    @Published var isImportingPatch: Bool = false
    @Published var patchImportProgress: Double = 0
    @Published var patchImportStatus: String = ""
    @Published var hasCustomPadMapping: Bool = false

    @Published var isPreparing: Bool = false
    @Published var isRunning: Bool = false
    @Published var closeRequested: Bool = false

    // Sheets & Alerts
    @Published var activeCrashReport: CrashReportData? = nil
    @Published var alertTitle: String = ""
    @Published var alertMessage: String = ""
    @Published var showAlert: Bool = false

    // Internal runtime state
    private var gameProcess: Process? = nil
    private var logFileHandle: FileHandle? = nil
    private var userStopped: Bool = false
    private var activeTraceSession: URL? = nil
    private var lastLoadedRawConfig = LauncherConfig()
    private var isBootstrapping = true

    var l10n: L10n { L10n(lang: language) }

    // MARK: - Paths
    let bundleResourcesDir: URL
    let binDir: URL
    let scriptsDir: URL
    let launcherPyDir: URL

    let appSupportDir: URL
    let userDir: URL
    let outDir: URL
    let configFile: URL
    let iniFile: URL
    let runLogFile: URL
    let prepareLogFile: URL
    let audioLogFile: URL
    let audioWavDir: URL
    let renderTraceFallbackLog: URL
    let renderTracesDir: URL
    let capturesDir: URL
    let reportsDir: URL
    let savesDir: URL
    let defaultDlcDir: URL
    let defaultPatchesDir: URL
    let mappingFile: URL
    let windowIconFile: URL
    let stampFile: URL

    var coreExecutable: URL {
        binDir.appendingPathComponent("basara4-core")
    }

    var patchToolExecutable: URL {
        binDir.appendingPathComponent("basara4-patch-tool")
    }

    var activePatchesDir: URL {
        let trimmed = patchesDirPath.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultPatchesDir : URL(fileURLWithPath: trimmed)
    }

    var kosmicKrispIcd: URL {
        binDir.appendingPathComponent("vulkan/kosmickrisp_mesa_icd.json")
    }

    // MARK: - Init
    init() {
        let fm = FileManager.default
        let resources = Bundle.main.resourceURL ?? URL(fileURLWithPath: fm.currentDirectoryPath)
        self.bundleResourcesDir = resources
        self.binDir = resources.appendingPathComponent("bin")
        self.scriptsDir = resources.appendingPathComponent("scripts")
        self.launcherPyDir = resources.appendingPathComponent("launcher_py")

        let appSupportRoot = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        self.appSupportDir = appSupportRoot.appendingPathComponent(Self.appSupportName, isDirectory: true)
        self.userDir = appSupportDir.appendingPathComponent("user", isDirectory: true)
        self.outDir = appSupportDir.appendingPathComponent("out", isDirectory: true)
        self.configFile = userDir.appendingPathComponent("launcher.json")
        self.iniFile = userDir.appendingPathComponent("basara4.ini")
        self.runLogFile = userDir.appendingPathComponent("last_run.log")
        self.prepareLogFile = userDir.appendingPathComponent("prepare.log")
        self.audioLogFile = userDir.appendingPathComponent("audio_debug.log")
        self.audioWavDir = userDir.appendingPathComponent("audio_wav", isDirectory: true)
        self.renderTraceFallbackLog = userDir.appendingPathComponent("render_trace.log")
        self.renderTracesDir = userDir.appendingPathComponent("render_traces", isDirectory: true)
        self.capturesDir = userDir.appendingPathComponent("captures", isDirectory: true)
        self.reportsDir = userDir.appendingPathComponent("reports", isDirectory: true)
        self.savesDir = userDir.appendingPathComponent("savedata", isDirectory: true)
        self.defaultDlcDir = userDir.appendingPathComponent("dlc", isDirectory: true)
        self.defaultPatchesDir = userDir.appendingPathComponent("patches/CUSA01159", isDirectory: true)
        self.mappingFile = userDir.appendingPathComponent("gamepad_mapping.txt")
        self.windowIconFile = userDir.appendingPathComponent("window_icon.bmp")
        self.stampFile = outDir.appendingPathComponent("prepared.json")

        let savedLangRaw = UserDefaults.standard.string(forKey: "Basara4Language")
        self.language = savedLangRaw.flatMap(AppLanguage.init(rawValue:)) ?? AppLanguage.systemDefault()

        ensureBaseDirectories()
        loadConfiguration()
        loadIniIntoUI()
        refreshGameMetadataAndArt()
        refreshPatchRecords()
        refreshImageState()
        refreshDlcRecords()
        refreshPadStatus()

        self.statusMessage = L10n(lang: self.language).statusReady
        self.isBootstrapping = false
    }

    private func ensureBaseDirectories() {
        let fm = FileManager.default
        for dir in [appSupportDir, userDir, outDir, defaultDlcDir, defaultPatchesDir, savesDir, capturesDir, reportsDir] {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }

    func updateWindowTitle() {
        DispatchQueue.main.async {
            for win in NSApp.windows {
                if win.isVisible || win.isMainWindow {
                    win.title = self.l10n.windowTitle
                }
            }
        }
    }

    private func refreshStaticStatusIfIdle() {
        if !isPreparing && !isRunning {
            statusMessage = l10n.statusReady
            statusTone = .normal
        }
    }

    // MARK: - Optional Data Import
    func inspectImportSource(_ folder: URL) -> ImportInspection {
        let fm = FileManager.default
        let srcUser = folder.appendingPathComponent("user")
        let srcOut = folder.appendingPathComponent("out")

        let hasConfig = fm.fileExists(atPath: srcUser.appendingPathComponent("launcher.json").path)
            || fm.fileExists(atPath: srcUser.appendingPathComponent("basara4.ini").path)
            || fm.fileExists(atPath: srcUser.appendingPathComponent("gamepad_mapping.txt").path)

        let srcSaves = srcUser.appendingPathComponent("savedata")
        let hasSaveContents = (try? fm.contentsOfDirectory(atPath: srcSaves.path))?.isEmpty == false
        let hasTrophies = fm.fileExists(atPath: srcUser.appendingPathComponent("trophies.dat").path)
        let hasSaves = hasSaveContents || hasTrophies

        let srcDlc = srcUser.appendingPathComponent("dlc")
        let dlcItems = SfoParser.scanDlcDirectory(srcDlc)
        let hasDlc = !dlcItems.isEmpty

        let hasOut = fm.fileExists(atPath: srcOut.appendingPathComponent("boot-linked.bin").path)
            && fm.fileExists(atPath: srcOut.appendingPathComponent("eboot.elf").path)
            && fm.fileExists(atPath: srcOut.appendingPathComponent("prepared.json").path)

        return ImportInspection(
            hasConfig: hasConfig,
            hasSaves: hasSaves,
            hasDlc: hasDlc,
            dlcCount: dlcItems.filter(\.isValid).count,
            hasOut: hasOut
        )
    }

    func performImport(_ options: ImportOptions) -> String {
        let fm = FileManager.default
        let srcUser = options.sourceURL.appendingPathComponent("user")
        let srcOut = options.sourceURL.appendingPathComponent("out")
        var importedParts: [String] = []

        func copyReplacing(from src: URL, to dst: URL) throws {
            guard fm.fileExists(atPath: src.path) else { return }
            if fm.fileExists(atPath: dst.path) {
                try fm.removeItem(at: dst)
            }
            try fm.createDirectory(at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fm.copyItem(at: src, to: dst)
        }

        do {
            if options.importConfig {
                for name in ["launcher.json", "basara4.ini", "gamepad_mapping.txt"] {
                    let s = srcUser.appendingPathComponent(name)
                    if fm.fileExists(atPath: s.path) {
                        try copyReplacing(from: s, to: userDir.appendingPathComponent(name))
                    }
                }
                importedParts.append(l10n.t("settings", "启动器配置", "啟動器設定"))
            }

            if options.importSaves {
                for name in ["savedata", "trophies.dat", "trophy_texts.txt", "trophy", "shader"] {
                    let s = srcUser.appendingPathComponent(name)
                    if fm.fileExists(atPath: s.path) {
                        try copyReplacing(from: s, to: userDir.appendingPathComponent(name))
                    }
                }
                importedParts.append(l10n.t("saves & trophies", "存档与奖杯", "存檔與獎盃"))
            }

            let srcDlc = srcUser.appendingPathComponent("dlc")
            if fm.fileExists(atPath: srcDlc.path) {
                switch options.importDlcMode {
                case .copy:
                    try copyReplacing(from: srcDlc, to: defaultDlcDir)
                    dlcDirPath = defaultDlcDir.path
                    importedParts.append(l10n.t("DLC (copied)", "DLC（已复制）", "DLC（已複製）"))
                case .reference:
                    dlcDirPath = srcDlc.path
                    importedParts.append(l10n.t("DLC path", "DLC 路径", "DLC 路徑"))
                case .none:
                    break
                }
            }

            if options.importOutImage && fm.fileExists(atPath: srcOut.path) {
                let imageFiles = [
                    "analysis.json", "boot.bin", "boot-libc.bin", "boot-linked.bin",
                    "content.bin", "content-profile.json", "eboot.elf", "entry.bin",
                    "libc-link.json", "link.json", "prepared.json", "isa-rewrite.bin",
                ]
                var copiedAny = false
                for name in imageFiles {
                    let s = srcOut.appendingPathComponent(name)
                    if fm.fileExists(atPath: s.path) {
                        try copyReplacing(from: s, to: outDir.appendingPathComponent(name))
                        copiedAny = true
                    }
                }
                if copiedAny {
                    importedParts.append(l10n.t("prepared image", "游戏镜像", "遊戲映像"))
                }
            }

            // Reload config & preserve selected DLC path if user opted to copy/reference
            let chosenDlcPath = (options.importDlcMode != .none) ? dlcDirPath : nil
            let currentLang = language
            loadConfiguration()
            loadIniIntoUI()
            language = currentLang
            if let chosen = chosenDlcPath, !chosen.isEmpty {
                dlcDirPath = chosen
            }
            saveConfiguration()
            refreshGameMetadataAndArt()
            refreshImageState()
            refreshDlcRecords()
            refreshPadStatus()

            if importedParts.isEmpty {
                return l10n.t("No matching items were found to import.", "未找到可导入的数据项。", "找不到可匯入的資料項目。")
            }
            let joined = importedParts.joined(separator: ", ")
            return l10n.t("Successfully imported: \(joined).", "已成功导入：\(joined)。", "已成功匯入：\(joined)。")
        } catch {
            return l10n.t("Import error: \(error.localizedDescription)", "导入失败：\(error.localizedDescription)", "匯入失敗：\(error.localizedDescription)")
        }
    }

    // MARK: - Config & INI Persistence
    func loadConfiguration() {
        var cfg = LauncherConfig()
        if let data = try? Data(contentsOf: configFile),
           let decoded = try? JSONDecoder().decode(LauncherConfig.self, from: data) {
            cfg = decoded
        }
        lastLoadedRawConfig = cfg

        if let langRaw = cfg.language, let parsedLang = AppLanguage(rawValue: langRaw) {
            language = parsedLang
        }

        gamePath = cfg.game
        dlcDirPath = cfg.dlc_dir.isEmpty ? defaultDlcDir.path : cfg.dlc_dir
        patchesDirPath = cfg.patches_dir.isEmpty ? defaultPatchesDir.path : cfg.patches_dir
        disabledPatches = Set(cfg.disabled_patches)
        displayMode = DisplayMode(rawValue: cfg.display_mode) ?? .windowed
        resolution = ResolutionPreset(rawValue: cfg.resolution) ?? .p720
        fpsLimit = FpsLimit(rawValue: cfg.fps_limit) ?? .fps60
        upscaler = UpscalerMode(rawValue: cfg.upscale) ?? .off
        anisotropy = AnisotropyLevel(rawValue: cfg.anisotropy) ?? .x2
        vsync = cfg.vsync
        rcas = cfg.rcas
        tracerEnabled = cfg.render_trace || cfg.audio_log
        wavCaptureEnabled = false
        inputMode = InputMode(rawValue: cfg.input_mode) ?? .controller
        selectedCheats = Set(cfg.cheats.compactMap(CheatOption.init(rawValue:)))
        keymap = cfg.keymap
        mouseCamera = cfg.mouse_camera
        mouseSensitivity = max(20, min(300, cfg.mouse_sens))
    }

    private func buildConfigStruct() -> LauncherConfig {
        var cfg = lastLoadedRawConfig
        cfg.game = gamePath.trimmingCharacters(in: .whitespacesAndNewlines)
        cfg.dlc_dir = dlcDirPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? defaultDlcDir.path : dlcDirPath.trimmingCharacters(in: .whitespacesAndNewlines)
        cfg.patches_dir = patchesDirPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? defaultPatchesDir.path : patchesDirPath.trimmingCharacters(in: .whitespacesAndNewlines)
        cfg.disabled_patches = disabledPatches.sorted()
        cfg.display_mode = displayMode.rawValue
        cfg.vsync = vsync
        cfg.fps_limit = fpsLimit.rawValue
        cfg.rcas = rcas
        cfg.anisotropy = anisotropy.rawValue
        cfg.resolution = resolution.rawValue
        cfg.upscale = upscaler.rawValue
        cfg.audio_log = tracerEnabled
        cfg.audio_wav = tracerEnabled && wavCaptureEnabled
        cfg.render_trace = tracerEnabled
        cfg.gpu_index = 0
        cfg.keymap = keymap
        cfg.mouse_camera = mouseCamera
        cfg.mouse_sens = mouseSensitivity
        cfg.cheats = CheatOption.allCases.filter { selectedCheats.contains($0) }.map(\.rawValue)
        cfg.input_mode = inputMode.rawValue
        cfg.language = language.rawValue
        return cfg
    }

    func saveConfiguration() {
        ensureBaseDirectories()
        let cfg = buildConfigStruct()
        lastLoadedRawConfig = cfg
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(cfg) {
            try? data.write(to: configFile, options: .atomic)
        }
        writeIniUpdates([
            "display_mode": cfg.display_mode,
            "vsync": cfg.vsync ? "1" : "0",
            "fps_limit": String(cfg.fps_limit),
            "rcas": cfg.rcas ? "1" : "0",
            "anisotropy": String(cfg.anisotropy),
            "render_resolution": cfg.resolution,
            "fsr1": cfg.upscale == UpscalerMode.fsr1.rawValue ? "1" : "0",
            "upscaler": "off",
            "jitter": "0",
            "object_motion": "0",
            "gpu_id": "0",
        ])
    }

    private func persistConfigQuietly() {
        guard !isBootstrapping else { return }
        saveConfiguration()
    }

    private func readIni() -> [String: String] {
        guard let text = try? String(contentsOf: iniFile, encoding: .utf8) else { return [:] }
        var map: [String: String] = [:]
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if let eq = line.firstIndex(of: "=") {
                let k = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
                let v = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
                map[k] = v
            }
        }
        return map
    }

    private func writeIniUpdates(_ updates: [String: String]) {
        var lines: [String] = []
        var seen = Set<String>()
        if let existing = try? String(contentsOf: iniFile, encoding: .utf8) {
            for line in existing.components(separatedBy: .newlines) {
                if line.isEmpty && lines.last == "" { continue }
                if let eq = line.firstIndex(of: "=") {
                    let key = String(line[..<eq])
                    if let replacement = updates[key] {
                        lines.append("\(key)=\(replacement)")
                        seen.insert(key)
                        continue
                    }
                }
                if !line.isEmpty {
                    lines.append(line)
                }
            }
        }
        for key in updates.keys.sorted() where !seen.contains(key) {
            if let val = updates[key] {
                lines.append("\(key)=\(val)")
            }
        }
        let body = lines.joined(separator: "\n") + "\n"
        try? body.write(to: iniFile, atomically: true, encoding: .utf8)
    }

    func loadIniIntoUI() {
        let ini = readIni()
        if let m = ini["display_mode"], let parsed = DisplayMode(rawValue: m) {
            displayMode = parsed
        }
        if let v = ini["vsync"] { vsync = (v == "1") }
        if let r = ini["rcas"] { rcas = (r == "1") }
        if let res = ini["render_resolution"], let parsed = ResolutionPreset(rawValue: res) {
            resolution = parsed
        }
        if let fsr = ini["fsr1"] {
            upscaler = (fsr == "1") ? .fsr1 : .off
        }
        if let anisoStr = ini["anisotropy"], let anisoVal = Int(anisoStr),
           let parsed = AnisotropyLevel(rawValue: anisoVal) {
            anisotropy = parsed
        }
    }

    // MARK: - Game Metadata, Art, DLC & Image Status
    func refreshGameMetadataAndArt() {
        let trimmed = gamePath.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackCover = bundleResourcesDir.appendingPathComponent("basara4_cover_fallback.png")

        if !trimmed.isEmpty {
            let dir = URL(fileURLWithPath: trimmed)
            let meta = SfoParser.readGameMeta(gameDir: dir)
            gameTitleId = meta.titleId ?? "CUSA01159"
            var effectiveVer = meta.appVer ?? ""
            for rec in patchRecords where rec.valid && rec.enabled {
                if !rec.appVer.isEmpty && rec.appVer.lowercased() != "mod" {
                    effectiveVer = rec.appVer
                }
            }
            gameAppVer = effectiveVer

            let iconUrl = dir.appendingPathComponent("sce_sys/icon0.png")
            if let img = NSImage(contentsOf: iconUrl) {
                coverImage = img
            } else {
                coverImage = NSImage(contentsOf: fallbackCover)
            }

            let pic1Url = dir.appendingPathComponent("sce_sys/pic1.png")
            backdropImage = NSImage(contentsOf: pic1Url)
        } else {
            gameTitleId = "CUSA01159"
            gameAppVer = ""
            coverImage = NSImage(contentsOf: fallbackCover)
            backdropImage = nil
        }
    }

    func refreshImageState() {
        let trimmed = gamePath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            imageState = .missingEboot
            return
        }
        let baseURL = URL(fileURLWithPath: trimmed)
        let baseEboot = baseURL.appendingPathComponent("eboot.bin")
        let fm = FileManager.default
        guard fm.fileExists(atPath: baseEboot.path) else {
            imageState = .missingEboot
            return
        }
        var effectiveEboot = baseEboot
        for rec in patchRecords where rec.valid && rec.enabled && rec.hasEboot {
            let cand = rec.folderPath.appendingPathComponent("eboot.bin")
            if fm.fileExists(atPath: cand.path) {
                effectiveEboot = cand
            }
        }
        if Self.checkImageReady(ebootURL: effectiveEboot, outDir: outDir, stampFile: stampFile) {
            imageState = .ready
        } else {
            imageState = .needsPrepare
        }
    }

    func refreshDlcRecords() {
        let folder = URL(fileURLWithPath: dlcDirPath.isEmpty ? defaultDlcDir.path : dlcDirPath)
        dlcRecords = SfoParser.scanDlcDirectory(folder)
    }

    // MARK: - Patch / Update Manager (.pkg & Unpacked Folders)
    private struct PatchScanPayload: Decodable {
        struct Entry: Decodable {
            let folder_name: String
            let folder_path: String
            let title: String
            let title_id: String
            let app_ver: String
            let content_id: String
            let category: String
            let file_count: Int
            let has_eboot: Bool
            let is_loose_mod: Bool
            let valid: Bool
            let error: String
        }
        let ok: Bool
        let entries: [Entry]?
    }

    private static func sanitizeFolderName(_ raw: String) -> String {
        var out = ""
        for ch in raw {
            if ch.isASCII && (ch.isLetter || ch.isNumber || ch == "_" || ch == "-" || ch == ".") {
                out.append(ch)
            } else if ch == " " {
                out.append("_")
            }
        }
        while out.first == "." || out.first == "_" { out.removeFirst() }
        while out.last == "." || out.last == "_" { out.removeLast() }
        if out.isEmpty { out = "patch" }
        if out.count > 64 { out = String(out.prefix(64)) }
        return out
    }

    func refreshPatchRecords() {
        let fm = FileManager.default
        let dir = activePatchesDir
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        var parsed: [PatchRecord] = []
        if fm.isExecutableFile(atPath: patchToolExecutable.path) {
            let res = Self.runSubprocess(
                executable: patchToolExecutable.path,
                arguments: ["scan", dir.path, "--title-id", gameTitleId],
                logHandle: nil
            )
            if res.exitCode == 0,
               let data = res.stdout.data(using: .utf8),
               let payload = try? JSONDecoder().decode(PatchScanPayload.self, from: data),
               payload.ok,
               let items = payload.entries {
                parsed = items.map { item in
                    PatchRecord(
                        folderName: item.folder_name,
                        folderPath: URL(fileURLWithPath: item.folder_path),
                        title: item.title,
                        titleId: item.title_id,
                        appVer: item.app_ver,
                        contentId: item.content_id,
                        category: item.category,
                        fileCount: item.file_count,
                        hasEboot: item.has_eboot,
                        isLooseMod: item.is_loose_mod,
                        valid: item.valid,
                        error: item.error,
                        enabled: item.valid && !disabledPatches.contains(item.folder_name)
                    )
                }
            }
        } else if let children = try? fm.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            for child in children.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                guard (try? child.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { continue }
                let fname = child.lastPathComponent
                let hasEboot = fm.fileExists(atPath: child.appendingPathComponent("eboot.bin").path)
                let sfoURL = child.appendingPathComponent("sce_sys/param.sfo")
                let hasSfo = fm.fileExists(atPath: sfoURL.path)
                if hasSfo, let sfoData = try? Data(contentsOf: sfoURL), let vals = try? SfoParser.parse(sfoData) {
                    let cat = vals["CATEGORY"] ?? ""
                    let tid = vals["TITLE_ID"] ?? ""
                    let title = vals["TITLE"] ?? fname
                    let appVer = vals["APP_VER"] ?? vals["VERSION"] ?? ""
                    let cid = vals["CONTENT_ID"] ?? ""
                    var valid = true
                    var err = ""
                    if cat == "ac" {
                        valid = false
                        err = "DLC package (CATEGORY=ac); use Manage DLC"
                    } else if !tid.isEmpty && tid != gameTitleId {
                        valid = false
                        err = "TITLE_ID \(tid) != \(gameTitleId)"
                    }
                    parsed.append(PatchRecord(
                        folderName: fname, folderPath: child, title: title, titleId: tid,
                        appVer: appVer, contentId: cid, category: cat, fileCount: 1,
                        hasEboot: hasEboot, isLooseMod: false, valid: valid, error: err,
                        enabled: valid && !disabledPatches.contains(fname)
                    ))
                } else if hasEboot
                            || fm.fileExists(atPath: child.appendingPathComponent("dvdroot_ps4").path)
                            || fm.fileExists(atPath: child.appendingPathComponent("nativePS4").path)
                            || fm.fileExists(atPath: child.appendingPathComponent("sce_module").path) {
                    parsed.append(PatchRecord(
                        folderName: fname, folderPath: child, title: fname, titleId: gameTitleId,
                        appVer: "mod", contentId: "", category: "mod", fileCount: 1,
                        hasEboot: hasEboot, isLooseMod: true, valid: true, error: "",
                        enabled: !disabledPatches.contains(fname)
                    ))
                } else {
                    parsed.append(PatchRecord(
                        folderName: fname, folderPath: child, title: fname, titleId: "",
                        appVer: "", contentId: "", category: "", fileCount: 0,
                        hasEboot: false, isLooseMod: false, valid: false,
                        error: "Missing sce_sys/param.sfo or dvdroot_ps4/", enabled: false
                    ))
                }
            }
        }

        patchRecords = parsed
        refreshGameMetadataAndArt()
        refreshImageState()
    }

    func togglePatch(_ record: PatchRecord) {
        guard record.valid, !isImportingPatch else { return }
        if disabledPatches.contains(record.folderName) {
            disabledPatches.remove(record.folderName)
        } else {
            disabledPatches.insert(record.folderName)
        }
        saveConfiguration()
        refreshPatchRecords()
    }

    func removePatch(_ record: PatchRecord) {
        guard !isImportingPatch else { return }
        let fm = FileManager.default
        if fm.isExecutableFile(atPath: patchToolExecutable.path) {
            _ = Self.runSubprocess(
                executable: patchToolExecutable.path,
                arguments: ["remove-overlay", record.folderPath.path],
                logHandle: nil
            )
        } else {
            try? fm.removeItem(at: record.folderPath)
        }
        disabledPatches.remove(record.folderName)
        saveConfiguration()
        refreshPatchRecords()
    }

    func openPatchesFolder() {
        let dir = activePatchesDir
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dir)
    }

    func importPatchFolder() {
        guard !isImportingPatch else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.title = l10n.patchesImportFolderButton
        guard panel.runModal() == .OK, let srcURL = panel.url else { return }

        let fm = FileManager.default
        let isValid = fm.fileExists(atPath: srcURL.appendingPathComponent("sce_sys/param.sfo").path)
            || fm.fileExists(atPath: srcURL.appendingPathComponent("dvdroot_ps4").path)
            || fm.fileExists(atPath: srcURL.appendingPathComponent("nativePS4").path)
            || fm.fileExists(atPath: srcURL.appendingPathComponent("sce_module").path)
            || fm.fileExists(atPath: srcURL.appendingPathComponent("eboot.bin").path)
        guard isValid else {
            presentAlert(title: l10n.patchesInvalidFolderTitle, message: l10n.patchesInvalidFolderMsg)
            return
        }

        let folderName = Self.sanitizeFolderName(srcURL.lastPathComponent)
        let destURL = activePatchesDir.appendingPathComponent(folderName, isDirectory: true)
        if srcURL.standardizedFileURL != destURL.standardizedFileURL {
            if fm.isExecutableFile(atPath: patchToolExecutable.path) {
                let res = Self.runSubprocess(
                    executable: patchToolExecutable.path,
                    arguments: ["import-folder", srcURL.path, destURL.path],
                    logHandle: nil
                )
                if res.exitCode != 0 {
                    presentAlert(title: l10n.patchesImportFailedTitle, message: res.stdout.isEmpty ? res.stderr : res.stdout)
                    return
                }
            } else {
                do {
                    try? fm.removeItem(at: destURL)
                    try fm.createDirectory(at: destURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try fm.copyItem(at: srcURL, to: destURL)
                } catch {
                    presentAlert(title: l10n.patchesImportFailedTitle, message: error.localizedDescription)
                    return
                }
            }
        }
        disabledPatches.remove(folderName)
        saveConfiguration()
        refreshPatchRecords()
    }

    func importPkgPatch() {
        guard !isImportingPatch else { return }
        let fm = FileManager.default
        guard fm.isExecutableFile(atPath: patchToolExecutable.path) else {
            presentAlert(title: l10n.patchesImportFailedTitle, message: l10n.patchesMissingToolMsg)
            return
        }

        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.title = l10n.patchesImportPkgButton
        if let pkgType = UTType(filenameExtension: "pkg") {
            panel.allowedContentTypes = [pkgType]
        }
        guard panel.runModal() == .OK, let pkgURL = panel.url else { return }

        let inspectRes = Self.runSubprocess(
            executable: patchToolExecutable.path,
            arguments: ["inspect", pkgURL.path],
            logHandle: nil
        )
        guard let inspectData = inspectRes.stdout.data(using: .utf8),
              let info = try? JSONDecoder().decode(PkgInspectInfo.self, from: inspectData),
              info.ok else {
            let errText: String
            if let d = inspectRes.stdout.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
               let e = obj["error"] as? String {
                errText = e
            } else {
                errText = inspectRes.stderr.isEmpty ? inspectRes.stdout : inspectRes.stderr
            }
            presentAlert(title: l10n.patchesInvalidPkgTitle, message: errText)
            return
        }

        let intoDlc = info.is_dlc ?? false
        let pkgTid = info.title_id ?? ""
        let appVer = info.app_ver ?? ""

        if intoDlc {
            let alert = NSAlert()
            alert.messageText = l10n.patchesDlcDetectedTitle
            alert.informativeText = l10n.patchesDlcDetectedMsg(pkgTid.isEmpty ? gameTitleId : pkgTid)
            alert.addButton(withTitle: l10n.alertOk)
            alert.addButton(withTitle: l10n.cancelButton)
            if alert.runModal() != .alertFirstButtonReturn { return }
        } else if !pkgTid.isEmpty && pkgTid != gameTitleId {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = l10n.patchesMismatchTitle
            alert.informativeText = l10n.patchesMismatchMsg(pkgTid, gameTitleId)
            alert.addButton(withTitle: l10n.patchesImportAnywayButton)
            alert.addButton(withTitle: l10n.cancelButton)
            if alert.runModal() != .alertFirstButtonReturn { return }
        }

        let folderName: String
        let destRoot: URL
        if intoDlc {
            let label = info.dlc_label ?? ""
            folderName = label.isEmpty ? Self.sanitizeFolderName(pkgURL.deletingPathExtension().lastPathComponent) : label
            destRoot = URL(fileURLWithPath: dlcDirPath.isEmpty ? defaultDlcDir.path : dlcDirPath)
        } else {
            var rawName = pkgURL.deletingPathExtension().lastPathComponent
            if !appVer.isEmpty && !rawName.contains(appVer) {
                rawName += "_v\(appVer)"
            }
            folderName = Self.sanitizeFolderName(rawName)
            destRoot = activePatchesDir
        }
        let destURL = destRoot.appendingPathComponent(folderName, isDirectory: true)
        let toolPath = patchToolExecutable.path
        let curLang = language

        isImportingPatch = true
        patchImportProgress = 0
        patchImportStatus = l10n.patchesExtractingWait

        Task {
            let extractError: String? = await Task.detached(priority: .userInitiated) {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: toolPath)
                proc.arguments = ["extract", pkgURL.path, destURL.path]
                let outPipe = Pipe()
                let errPipe = Pipe()
                proc.standardOutput = outPipe
                proc.standardError = errPipe

                do {
                    try proc.run()
                } catch {
                    return error.localizedDescription
                }

                let reader = outPipe.fileHandleForReading
                var buffer = Data()
                var finalOk: Bool? = nil
                var finalErr: String? = nil

                while true {
                    let chunk = reader.availableData
                    if chunk.isEmpty { break }
                    buffer.append(chunk)
                    while let nl = buffer.firstIndex(of: 0x0A) {
                        let lineData = buffer.subdata(in: 0..<nl)
                        buffer.removeSubrange(0...nl)
                        if let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
                           let kind = obj["type"] as? String {
                            if kind == "progress" {
                                let pct = obj["pct"] as? Int ?? 0
                                let item = obj["item"] as? String ?? ""
                                let msg = L10n(lang: curLang).patchesExtracting(pct, item)
                                await MainActor.run {
                                    self.patchImportProgress = Double(pct)
                                    self.patchImportStatus = msg
                                }
                            } else if kind == "result" {
                                finalOk = obj["ok"] as? Bool ?? false
                                finalErr = obj["error"] as? String
                            }
                        }
                    }
                }
                proc.waitUntilExit()
                if !buffer.isEmpty,
                   let obj = try? JSONSerialization.jsonObject(with: buffer) as? [String: Any],
                   (obj["type"] as? String) == "result" {
                    finalOk = obj["ok"] as? Bool ?? false
                    finalErr = obj["error"] as? String
                }
                if finalOk == true && proc.terminationStatus == 0 {
                    return nil
                }
                if let e = finalErr, !e.isEmpty { return e }
                let errStr = String(decoding: errPipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                return errStr.isEmpty ? "PKG extraction failed (exit \(proc.terminationStatus))" : errStr
            }.value

            self.isImportingPatch = false
            self.patchImportProgress = 0
            self.patchImportStatus = ""

            if let err = extractError {
                self.presentAlert(title: self.l10n.patchesImportFailedTitle, message: err)
            } else if intoDlc {
                self.refreshDlcRecords()
                self.presentAlert(title: self.l10n.patchesDlcImportedTitle, message: self.l10n.patchesDlcImportedMsg(folderName))
            } else {
                self.disabledPatches.remove(folderName)
                self.saveConfiguration()
            }
            self.refreshPatchRecords()
        }
    }

    func refreshPadStatus() {
        hasCustomPadMapping = FileManager.default.fileExists(atPath: mappingFile.path)
    }

    func resetCustomPadMapping() {
        let fm = FileManager.default
        guard fm.fileExists(atPath: mappingFile.path) else { return }
        let backup = userDir.appendingPathComponent("gamepad_mapping.txt.bak")
        try? fm.removeItem(at: backup)
        try? fm.moveItem(at: mappingFile, to: backup)
        refreshPadStatus()
    }

    func clearPreparedImageCache() {
        let fm = FileManager.default
        try? fm.removeItem(at: stampFile)
        for name in ["boot.bin", "boot-libc.bin", "boot-linked.bin", "eboot.elf", "content.bin", "patches.bin"] {
            try? fm.removeItem(at: outDir.appendingPathComponent(name))
        }
        refreshImageState()
    }

    nonisolated static func sha256Hex(of fileURL: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: fileURL) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while autoreleasepool(invoking: {
            let chunk = handle.readData(ofLength: 1 << 20)
            if chunk.isEmpty { return false }
            hasher.update(data: chunk)
            return true
        }) {}
        let digest = hasher.finalize()
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    nonisolated static func checkImageReady(ebootURL: URL, outDir: URL, stampFile: URL) -> Bool {
        let fm = FileManager.default
        guard let data = try? Data(contentsOf: stampFile),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let expectedHash = json["eboot_sha256"] as? String else {
            return false
        }
        for name in ["boot-linked.bin", "content.bin", "eboot.elf"] {
            if !fm.fileExists(atPath: outDir.appendingPathComponent(name).path) {
                return false
            }
        }
        guard let actualHash = sha256Hex(of: ebootURL) else { return false }
        return actualHash == expectedHash
    }

    // MARK: - Folder Pickers & Reveals
    func browseGameFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.title = l10n.gameFolderLabel
        if !gamePath.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: gamePath)
        }
        if panel.runModal() == .OK, let url = panel.url {
            gamePath = url.path
            saveConfiguration()
        }
    }

    func browseDlcFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.title = l10n.dlcChooseFolder
        if !dlcDirPath.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: dlcDirPath)
        }
        if panel.runModal() == .OK, var url = panel.url {
            // If user picked a single DLC folder containing sce_sys/param.sfo, step up to parent
            if FileManager.default.fileExists(atPath: url.appendingPathComponent("sce_sys/param.sfo").path) {
                url = url.deletingLastPathComponent()
            }
            dlcDirPath = url.path
            saveConfiguration()
            refreshDlcRecords()
        }
    }

    func openRunLog() {
        if FileManager.default.fileExists(atPath: runLogFile.path) {
            NSWorkspace.shared.open(runLogFile)
        } else {
            presentAlert(title: l10n.alertNoLogTitle, message: l10n.alertNoRunLog)
        }
    }

    func openAudioLog() {
        if FileManager.default.fileExists(atPath: audioLogFile.path) {
            NSWorkspace.shared.open(audioLogFile)
        } else {
            presentAlert(title: l10n.alertNoLogTitle, message: l10n.alertNoAudioLog)
        }
    }

    func openRenderLog() {
        let logUrl = latestTraceSession()?.appendingPathComponent("render_trace.log") ?? renderTraceFallbackLog
        if FileManager.default.fileExists(atPath: logUrl.path) {
            NSWorkspace.shared.open(logUrl)
        } else {
            presentAlert(title: l10n.alertNoLogTitle, message: l10n.alertNoRenderLog)
        }
    }

    func openCapturesFolder() {
        ensureBaseDirectories()
        NSWorkspace.shared.open(capturesDir)
    }

    func openSavesFolder() {
        ensureBaseDirectories()
        NSWorkspace.shared.open(savesDir)
    }

    func openAppDataFolder() {
        ensureBaseDirectories()
        NSWorkspace.shared.open(appSupportDir)
    }

    func openDlcFolder() {
        let folder = URL(fileURLWithPath: dlcDirPath.isEmpty ? defaultDlcDir.path : dlcDirPath)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(folder)
    }

    func presentAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }

    // MARK: - Python Resolution & Launch Pipeline
    nonisolated static func findPython3() -> String? {
        let candidates = [
            "/opt/homebrew/bin/python3",
            "/usr/local/bin/python3",
            "/usr/bin/python3",
        ]
        let fm = FileManager.default
        for path in candidates where fm.isExecutableFile(atPath: path) {
            return path
        }
        return nil
    }

    func playGame() {
        guard !isPreparing && !isRunning else { return }
        saveConfiguration()

        let trimmedGame = gamePath.trimmingCharacters(in: .whitespacesAndNewlines)
        let gameURL = URL(fileURLWithPath: trimmedGame)
        let ebootURL = gameURL.appendingPathComponent("eboot.bin")

        guard !trimmedGame.isEmpty, FileManager.default.fileExists(atPath: ebootURL.path) else {
            presentAlert(title: l10n.alertCannotStart, message: l10n.alertSelectGame)
            return
        }
        guard FileManager.default.isExecutableFile(atPath: coreExecutable.path) else {
            presentAlert(title: l10n.alertCannotStart, message: l10n.alertMissingCore)
            return
        }
        guard let pythonPath = Self.findPython3() else {
            presentAlert(title: l10n.alertCannotStart, message: l10n.alertMissingPython)
            return
        }

        isPreparing = true
        userStopped = false
        closeRequested = false
        statusTone = .active
        statusMessage = l10n.statusStarting

        let outDir = self.outDir
        let userDir = self.userDir
        let scriptsDir = self.scriptsDir
        let launcherPyDir = self.launcherPyDir
        let stampFile = self.stampFile
        let prepareLog = self.prepareLogFile
        let dlcDir = self.dlcDirPath.isEmpty ? self.defaultDlcDir.path : self.dlcDirPath
        let enabledPatchDirs = self.patchRecords.filter { $0.valid && $0.enabled }.map(\.folderPath)
        let patchToolPath = self.patchToolExecutable.path
        let chosenFps = self.fpsLimit
        let chosenRes = self.resolution
        let chosenCheats = CheatOption.allCases.filter { self.selectedCheats.contains($0) }.map(\.rawValue)

        Task {
            let prepResult = await Task.detached(priority: .userInitiated) {
                return Self.runPreparationPipeline(
                    pythonPath: pythonPath,
                    patchToolPath: patchToolPath,
                    gameURL: gameURL,
                    ebootURL: ebootURL,
                    enabledPatchDirs: enabledPatchDirs,
                    dlcDir: dlcDir,
                    outDir: outDir,
                    userDir: userDir,
                    scriptsDir: scriptsDir,
                    launcherPyDir: launcherPyDir,
                    stampFile: stampFile,
                    prepareLog: prepareLog,
                    fpsLimit: chosenFps,
                    resolution: chosenRes,
                    cheats: chosenCheats,
                    progress: { stepText in
                        Task { @MainActor in
                            self.statusMessage = stepText
                        }
                    },
                    lang: await MainActor.run { self.language }
                )
            }.value

            self.isPreparing = false
            self.refreshImageState()

            if let err = prepResult.error {
                self.statusTone = .error
                self.statusMessage = err
                self.presentAlert(title: self.l10n.alertCannotStart, message: err)
                return
            }

            if prepResult.fpsFallback {
                self.fpsLimit = .fps60
                self.saveConfiguration()
            }

            self.launchCoreProcess(
                gameURL: prepResult.effectiveGameURL ?? gameURL,
                dlcDir: dlcDir,
                patchArgs: prepResult.patchArgs,
                noticePrefix: prepResult.fpsFallback ? (self.l10n.alertFpsFallback + " ") : ""
            )
        }
    }

    private struct PrepResult {
        var error: String? = nil
        var effectiveGameURL: URL? = nil
        var patchArgs: [String] = []
        var fpsFallback: Bool = false
    }

    nonisolated private static func runSubprocess(
        executable: String,
        arguments: [String],
        logHandle: FileHandle?
    ) -> (exitCode: Int32, stdout: String, stderr: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = arguments

        let outPipe = Pipe()
        let errPipe = Pipe()
        if let logHandle {
            proc.standardOutput = logHandle
            proc.standardError = logHandle
        } else {
            proc.standardOutput = outPipe
            proc.standardError = errPipe
        }

        do {
            try proc.run()
            proc.waitUntilExit()
        } catch {
            return (-1, "", error.localizedDescription)
        }

        if logHandle != nil {
            return (proc.terminationStatus, "", "")
        }
        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        return (
            proc.terminationStatus,
            String(decoding: outData, as: UTF8.self),
            String(decoding: errData, as: UTF8.self)
        )
    }

    nonisolated private static func runPreparationPipeline(
        pythonPath: String,
        patchToolPath: String,
        gameURL: URL,
        ebootURL: URL,
        enabledPatchDirs: [URL],
        dlcDir: String,
        outDir: URL,
        userDir: URL,
        scriptsDir: URL,
        launcherPyDir: URL,
        stampFile: URL,
        prepareLog: URL,
        fpsLimit: FpsLimit,
        resolution: ResolutionPreset,
        cheats: [String],
        progress: @escaping @Sendable (String) -> Void,
        lang: AppLanguage
    ) -> PrepResult {
        let l10n = L10n(lang: lang)
        let fm = FileManager.default
        try? fm.createDirectory(at: outDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: userDir, withIntermediateDirectories: true)

        var effectiveGameURL = gameURL
        var effectiveEbootURL = ebootURL

        if !enabledPatchDirs.isEmpty {
            progress(l10n.statusApplyingGamePatches(enabledPatchDirs.count))
            guard fm.isExecutableFile(atPath: patchToolPath) else {
                return PrepResult(error: l10n.patchesMissingToolMsg)
            }
            let mergedURL = outDir.appendingPathComponent("merged_app0", isDirectory: true)
            var overlayArgs = ["build-overlay", "--base", gameURL.path, "--out", mergedURL.path]
            for p in enabledPatchDirs {
                overlayArgs += ["--patch", p.path]
            }
            let overlayRes = runSubprocess(executable: patchToolPath, arguments: overlayArgs, logHandle: nil)
            if overlayRes.exitCode != 0 {
                let msg: String
                if let d = overlayRes.stdout.data(using: .utf8),
                   let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                   let e = obj["error"] as? String {
                    msg = e
                } else {
                    msg = overlayRes.stderr.isEmpty ? overlayRes.stdout : overlayRes.stderr
                }
                return PrepResult(error: "Cannot build patch overlay: \(msg)")
            }
            effectiveGameURL = mergedURL
            effectiveEbootURL = mergedURL.appendingPathComponent("eboot.bin")
        }

        if !checkImageReady(ebootURL: effectiveEbootURL, outDir: outDir, stampFile: stampFile) {
            let pipeline: [(String, [String])] = [
                ("prepare.py", []),
                ("link_libc.py", []),
                ("link_modules.py", []),
                ("content_profile.py", ["--sku", "full"]),
                ("isa_rewrite.py", []),
            ]
            fm.createFile(atPath: prepareLog.path, contents: nil)
            let logHandle = try? FileHandle(forWritingTo: prepareLog)
            defer { try? logHandle?.close() }

            for (idx, (scriptName, extra)) in pipeline.enumerated() {
                let shortName = scriptName.replacingOccurrences(of: ".py", with: "")
                progress(l10n.statusPreparing(step: idx + 1, total: pipeline.count, name: shortName))
                let scriptPath = scriptsDir.appendingPathComponent(scriptName).path
                let args = [scriptPath, effectiveGameURL.path, "--out", outDir.path] + extra
                let res = runSubprocess(executable: pythonPath, arguments: args, logHandle: logHandle)
                if res.exitCode != 0 {
                    return PrepResult(error: "\(scriptName) failed (exit \(res.exitCode)). See user/prepare.log")
                }
            }

            if let sha = sha256Hex(of: effectiveEbootURL) {
                let stampObj: [String: String] = ["eboot_sha256": sha, "game": effectiveGameURL.path]
                if let data = try? JSONSerialization.data(withJSONObject: stampObj, options: [.prettyPrinted]) {
                    try? data.write(to: stampFile, options: .atomic)
                }
            }
        }

        // Always refresh content_profile.py for DLC changes
        progress(l10n.statusLoadingDlc)
        if !fm.fileExists(atPath: prepareLog.path) {
            fm.createFile(atPath: prepareLog.path, contents: nil)
        }
        if let appendHandle = try? FileHandle(forWritingTo: prepareLog) {
            _ = try? appendHandle.seekToEnd()
            let contentScript = scriptsDir.appendingPathComponent("content_profile.py").path
            let contentArgs = [contentScript, effectiveGameURL.path, "--out", outDir.path, "--sku", "full", "--dlc-dir", dlcDir]
            let res = runSubprocess(executable: pythonPath, arguments: contentArgs, logHandle: appendHandle)
            try? appendHandle.close()
            if res.exitCode != 0 {
                return PrepResult(error: "content_profile.py failed (exit \(res.exitCode)). See user/prepare.log")
            }
        }

        // Build patches.bin if FPS != 60, cheats enabled, or non-native resolution
        let needsPatching = (fpsLimit != .fps60) || !cheats.isEmpty || (resolution != .native)
        var patchArgs: [String] = []
        var fpsFallback = false

        if needsPatching {
            progress(l10n.statusBuildingPatches)
            let runnerPath = launcherPyDir.appendingPathComponent("patch_runner.py").path
            let patchesOut = outDir.appendingPathComponent("patches.bin").path
            var args = [
                runnerPath,
                "--elf", outDir.appendingPathComponent("eboot.elf").path,
                "--out", patchesOut,
                "--game", effectiveGameURL.path,
                "--resolution", resolution.rawValue,
            ]
            if fpsLimit != .fps60 {
                args.append("--unlimited-fps")
            }
            if !cheats.isEmpty {
                args += ["--cheats", cheats.joined(separator: ",")]
            }

            let res = runSubprocess(executable: pythonPath, arguments: args, logHandle: nil)
            if res.exitCode != 0 {
                let errMsg = res.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                return PrepResult(error: errMsg.isEmpty ? "Patch compilation failed (exit \(res.exitCode))" : errMsg)
            }
            if let data = res.stdout.data(using: .utf8),
               let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let writesCount = parsed["writes"] as? Int ?? 0
                let hasUnlimited = parsed["has_unlimited_fps"] as? Bool ?? false
                if writesCount > 0 {
                    patchArgs = ["--patches", patchesOut]
                }
                if fpsLimit != .fps60 && !hasUnlimited {
                    fpsFallback = true
                }
            }
        }

        return PrepResult(error: nil, effectiveGameURL: effectiveGameURL, patchArgs: patchArgs, fpsFallback: fpsFallback)
    }

    private func ensureWindowIconBmp(from gameURL: URL) {
        let fm = FileManager.default
        if fm.fileExists(atPath: windowIconFile.path) { return }
        let srcIcon = gameURL.appendingPathComponent("sce_sys/icon0.png")
        guard let image = NSImage(contentsOf: srcIcon) else { return }
        let size = NSSize(width: 128, height: 128)
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: 128,
            pixelsHigh: 128,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        guard let rep else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        if let bmpData = rep.representation(using: .bmp, properties: [:]) {
            try? bmpData.write(to: windowIconFile, options: .atomic)
        }
    }

    private func createTraceSession() -> URL? {
        let fm = FileManager.default
        try? fm.createDirectory(at: renderTracesDir, withIntermediateDirectories: true)
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyyMMdd-HHmmss"
        let base = fmt.string(from: Date())
        for n in 1...99 {
            let name = (n == 1) ? base : "\(base)-\(n)"
            let candidate = renderTracesDir.appendingPathComponent(name, isDirectory: true)
            if !fm.fileExists(atPath: candidate.path) {
                do {
                    try fm.createDirectory(at: candidate, withIntermediateDirectories: false)
                    for cfgFile in [configFile, iniFile] where fm.fileExists(atPath: cfgFile.path) {
                        try? fm.copyItem(at: cfgFile, to: candidate.appendingPathComponent(cfgFile.lastPathComponent))
                    }
                    return candidate
                } catch {
                    continue
                }
            }
        }
        return nil
    }

    private func latestTraceSession() -> URL? {
        let fm = FileManager.default
        guard let dirs = try? fm.contentsOfDirectory(
            at: renderTracesDir,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }
        return dirs
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .last
    }

    private func buildRuntimeEnvironment() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        let oldPath = env["PATH"] ?? "/usr/bin:/bin"
        env["PATH"] = "\(binDir.path):\(oldPath)"
        env["SPARTAN_USER_DIR"] = userDir.path
        env["SPARTAN_GPU_USER_DIR"] = userDir.path
        env["SPARTAN_UI_LANGUAGE"] = language.spartanUiLanguage
        env["SPARTAN_CONFIG"] = iniFile.path
        env["SPARTAN_WINDOW_TITLE"] = l10n.gameWindowTitle
        env["ROSETTA_ADVERTISE_AVX"] = "1"

        if FileManager.default.fileExists(atPath: kosmicKrispIcd.path) {
            env["VK_DRIVER_FILES"] = kosmicKrispIcd.path
            env["VK_ICD_FILENAMES"] = kosmicKrispIcd.path
        }

        env["DISABLE_LAYER_AMD_SWITCHABLE_GRAPHICS_1"] = "1"
        env["SPARTAN_FILE_TRACE"] = "1"
        env["SPARTAN_GPU_ID"] = "0"

        if resolution.isHighRes {
            env["SPARTAN_DMEM_MB"] = "4800"
        } else {
            env.removeValue(forKey: "SPARTAN_DMEM_MB")
        }

        if FileManager.default.fileExists(atPath: windowIconFile.path) {
            env["SPARTAN_WINDOW_ICON"] = windowIconFile.path
        }
        if FileManager.default.fileExists(atPath: mappingFile.path) {
            env["SDL_GAMECONTROLLERCONFIG_FILE"] = mappingFile.path
        }

        if tracerEnabled {
            env["SPARTAN_AUDIO_DEBUG"] = audioLogFile.path
            let traceLog = activeTraceSession?.appendingPathComponent("render_trace.log") ?? renderTraceFallbackLog
            env["SPARTAN_RENDER_TRACE"] = traceLog.path
            env["SPARTAN_FRAME_CAPTURE_KEY"] = "1"
            if wavCaptureEnabled {
                env["SPARTAN_AUDIO_WAV_DIR"] = audioWavDir.path
            } else {
                env.removeValue(forKey: "SPARTAN_AUDIO_WAV_DIR")
            }
        } else {
            env.removeValue(forKey: "SPARTAN_AUDIO_DEBUG")
            env.removeValue(forKey: "SPARTAN_AUDIO_WAV_DIR")
            env.removeValue(forKey: "SPARTAN_RENDER_TRACE")
            env.removeValue(forKey: "SPARTAN_FRAME_CAPTURE_KEY")
        }

        if fpsLimit != .fps60 {
            env["SPARTAN_VBLANK_HZ"] = "0"
            env["SPARTAN_FPS_LIMIT"] = String(fpsLimit.rawValue)
        } else {
            env.removeValue(forKey: "SPARTAN_VBLANK_HZ")
            env.removeValue(forKey: "SPARTAN_FPS_LIMIT")
        }

        // Keyboard & Mouse mapping
        var mergedMap = KeymapDefaults.bindings
        for (k, v) in keymap { mergedMap[k] = v }
        let specParts = KeymapDefaults.orderedKeys.compactMap { btn -> String? in
            guard let src = mergedMap[btn], !src.isEmpty else { return nil }
            return "\(btn)=\(src)"
        }
        if !specParts.isEmpty {
            env["SPARTAN_KEY_MAP"] = specParts.joined(separator: ",")
        }

        if mouseCamera {
            env["SPARTAN_MOUSE_LOCK"] = "1"
            env["SPARTAN_MOUSE_AIM_STYLE"] = "0"
            env["SPARTAN_MOUSE_AIM_SENSITIVITY"] = String(mouseSensitivity)
        } else {
            env.removeValue(forKey: "SPARTAN_MOUSE_LOCK")
        }

        env["SPARTAN_INPUT_MODE"] = inputMode.rawValue
        env["SPARTAN_UPSCALER"] = "off"
        env["SPARTAN_OBJECT_MOTION"] = "0"

        if resolution.isSubNative {
            env["SPARTAN_RENDER_RES"] = "\(resolution.renderWidth)x\(resolution.renderHeight)"
        } else {
            env.removeValue(forKey: "SPARTAN_RENDER_RES")
        }

        return env
    }

    private func launchCoreProcess(gameURL: URL, dlcDir: String, patchArgs: [String], noticePrefix: String) {
        let fm = FileManager.default
        ensureBaseDirectories()
        ensureWindowIconBmp(from: gameURL)

        if tracerEnabled && fm.fileExists(atPath: audioLogFile.path) {
            let prev = userDir.appendingPathComponent("audio_debug.previous.log")
            try? fm.removeItem(at: prev)
            try? fm.moveItem(at: audioLogFile, to: prev)
        }

        activeTraceSession = tracerEnabled ? createTraceSession() : nil

        if tracerEnabled && wavCaptureEnabled {
            try? fm.createDirectory(at: audioWavDir, withIntermediateDirectories: true)
            if let oldWavs = try? fm.contentsOfDirectory(at: audioWavDir, includingPropertiesForKeys: nil) {
                for wav in oldWavs where wav.pathExtension.lowercased() == "wav" {
                    try? fm.removeItem(at: wav)
                }
            }
        }

        var args: [String] = [
            outDir.appendingPathComponent("boot-linked.bin").path,
            "--content-profile", outDir.appendingPathComponent("content.bin").path,
            "--app0", gameURL.path,
            "--user", userDir.path,
            "--dlc-dir", dlcDir,
            "--no-game-hooks",
            "--timeout", "0",
        ]
        let isaTable = outDir.appendingPathComponent("isa-rewrite.bin")
        if fm.fileExists(atPath: isaTable.path) {
            args += ["--isa-rewrite", isaTable.path]
        }
        args += patchArgs

        fm.createFile(atPath: runLogFile.path, contents: nil)
        let handle = try? FileHandle(forWritingTo: runLogFile)
        self.logFileHandle = handle

        let proc = Process()
        proc.executableURL = coreExecutable
        proc.arguments = args
        proc.currentDirectoryURL = userDir
        proc.environment = buildRuntimeEnvironment()
        if let handle {
            proc.standardOutput = handle
            proc.standardError = handle
        }

        proc.terminationHandler = { [weak self] finished in
            let code = finished.terminationStatus
            Task { @MainActor [weak self] in
                self?.handleGameExited(exitCode: code)
            }
        }

        do {
            try proc.run()
            self.gameProcess = proc
            self.isRunning = true
            self.statusTone = .success

            if wavCaptureEnabled {
                wavCaptureEnabled = false
                saveConfiguration()
            }

            if tracerEnabled {
                statusMessage = noticePrefix + l10n.statusRunningTrace(sessionName: activeTraceSession?.lastPathComponent)
            } else {
                statusMessage = noticePrefix + l10n.statusRunningNormal()
            }
        } catch {
            try? handle?.close()
            self.logFileHandle = nil
            self.statusTone = .error
            self.statusMessage = error.localizedDescription
            self.presentAlert(title: l10n.alertCannotStart, message: error.localizedDescription)
        }
    }

    func stopGame() {
        guard let proc = gameProcess, proc.isRunning else { return }
        userStopped = true
        if closeRequested {
            kill(proc.processIdentifier, SIGKILL)
            statusTone = .warning
            statusMessage = l10n.statusForcedStop
        } else {
            closeRequested = true
            kill(proc.processIdentifier, SIGTERM)
            statusTone = .warning
            statusMessage = l10n.statusClosingGame
        }
    }

    func forceTerminateIfRunning() {
        if let proc = gameProcess, proc.isRunning {
            userStopped = true
            kill(proc.processIdentifier, SIGKILL)
            proc.waitUntilExit()
        }
    }

    private func handleGameExited(exitCode: Int32) {
        try? logFileHandle?.close()
        logFileHandle = nil
        gameProcess = nil
        isRunning = false
        closeRequested = false

        if let session = activeTraceSession, FileManager.default.fileExists(atPath: runLogFile.path) {
            try? FileManager.default.copyItem(
                at: runLogFile,
                to: session.appendingPathComponent("last_run.log")
            )
        }
        activeTraceSession = nil

        // Sync any live overlay setting changes back from basara4.ini
        loadIniIntoUI()

        if exitCode != 0 && !userStopped {
            let hex = String(format: "0x%X", UInt32(bitPattern: exitCode))
            statusTone = .error
            statusMessage = l10n.statusExitedWithError(hex)
            activeCrashReport = buildCrashReportData(exitCode: exitCode)
        } else {
            statusTone = .normal
            statusMessage = userStopped ? l10n.statusForcedStop : l10n.statusGameClosed
        }
    }

    // MARK: - Crash Diagnostics & Privacy-Masked ZIP Report
    private func buildCrashReportData(exitCode: Int32) -> CrashReportData {
        let hex = String(format: "0x%X", UInt32(bitPattern: exitCode))
        let content = (try? String(contentsOf: runLogFile, encoding: .utf8)) ?? ""
        let lines = content.components(separatedBy: .newlines)

        let patterns = [
            "STOP:", "Fault:", "GPU [Debug] <Critical>", "Failed to create graphics pipeline",
            "Failed to create compute pipeline", "ASSERT_MSG", "vk::Result=", "VK_ERROR_",
            "GPU [Render.Vulkan] <Error>", "guest raised debug exception", "guest memory",
            "Failed allocating", "Required Vulkan", "Vulkan 1.3 is required", "Failed to create",
        ]

        var detected: [String] = []
        for line in lines.reversed() {
            if line.contains("File trace:") { continue }
            for p in patterns where line.contains(p) {
                let clean = line.trimmingCharacters(in: .whitespaces)
                if !detected.contains(clean) {
                    detected.append(clean)
                }
                if detected.count >= 5 { break }
            }
            if detected.count >= 5 { break }
        }
        if detected.isEmpty {
            detected = [l10n.t("No known fatal error signature found in last_run.log.", "日志中未匹配到已知错误特征（游戏突然退出）。", "日誌中未比對到已知錯誤特徵（遊戲突然結束）。")]
        }

        let nonTrace = lines.filter { !$0.contains("File trace:") && !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let tail = nonTrace.suffix(14).joined(separator: "\n")
        let joinedLow = (detected.joined(separator: "\n") + "\n" + tail).lowercased()

        var hints: [String] = []
        if joinedLow.contains("guest memory") || joinedLow.contains("error_commitment_limit") {
            hints.append(l10n.hintOutOfMem)
        }
        if joinedLow.contains("out_of_device_memory") || joinedLow.contains("out_of_host_memory") || joinedLow.contains("failed allocating") {
            hints.append(l10n.hintOutOfVram)
        }
        if joinedLow.contains("vulkan 1.3") || joinedLow.contains("required vulkan") || joinedLow.contains("failed to create") {
            hints.append(l10n.hintVulkan)
        }
        if joinedLow.contains("device lost") || joinedLow.contains("vk_error_device_lost") {
            hints.append(l10n.hintDeviceLost)
        }
        if joinedLow.contains("pipeline") {
            hints.append(l10n.hintPipeline)
        }
        if joinedLow.contains("missing movbe") || joinedLow.contains("rosetta") || exitCode == -1 {
            hints.append(l10n.hintRosetta)
        }

        return CrashReportData(
            exitCode: exitCode,
            exitHex: hex,
            hints: hints,
            detectedErrors: detected,
            tailLines: tail
        )
    }

    func saveDiagnosticReport() {
        ensureBaseDirectories()
        let fm = FileManager.default
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = fmt.string(from: Date())
        let zipName = "report-\(stamp).zip"
        let zipURL = reportsDir.appendingPathComponent(zipName)

        let stageDir = fm.temporaryDirectory.appendingPathComponent("basara4-report-\(stamp)", isDirectory: true)
        try? fm.removeItem(at: stageDir)
        do {
            try fm.createDirectory(at: stageDir, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: stageDir) }

            let userName = NSUserName()
            let homePath = fm.homeDirectoryForCurrentUser.path
            let hostName = Host.current().localizedName ?? ""

            func mask(_ text: String) -> String {
                var out = text
                if !gamePath.isEmpty { out = out.replacingOccurrences(of: gamePath, with: "<GAME_DIR>") }
                if !dlcDirPath.isEmpty { out = out.replacingOccurrences(of: dlcDirPath, with: "<DLC_DIR>") }
                if !patchesDirPath.isEmpty { out = out.replacingOccurrences(of: patchesDirPath, with: "<PATCHES_DIR>") }
                out = out.replacingOccurrences(of: appSupportDir.path, with: "<APP_DATA>")
                out = out.replacingOccurrences(of: homePath, with: "<HOME>")
                if !userName.isEmpty { out = out.replacingOccurrences(of: userName, with: "<USER>") }
                if !hostName.isEmpty { out = out.replacingOccurrences(of: hostName, with: "<HOST>") }
                return out
            }

            let sysInfo = """
            Basara 4 macOS Launcher v\(Self.version)
            Date: \(ISO8601DateFormatter().string(from: Date()))
            macOS: \(ProcessInfo.processInfo.operatingSystemVersionString)
            Memory: \(ProcessInfo.processInfo.physicalMemory / (1024 * 1024)) MB
            Title: \(gameTitleId) (ver \(gameAppVer.isEmpty ? "unknown" : gameAppVer))
            Display: \(displayMode.rawValue), Res: \(resolution.rawValue) (\(resolution.renderWidth)x\(resolution.renderHeight)), FPS: \(fpsLimit.rawValue), FSR1: \(upscaler.rawValue), Aniso: \(anisotropy.rawValue)x, VSync: \(vsync), RCAS: \(rcas)
            Input: \(inputMode.rawValue), Cheats: \(selectedCheats.map(\.rawValue).sorted().joined(separator: ", "))
            """
            try mask(sysInfo).write(to: stageDir.appendingPathComponent("summary.txt"), atomically: true, encoding: .utf8)

            let candidateLogs: [(URL, String)] = [
                (runLogFile, "last_run.log"),
                (prepareLogFile, "prepare.log"),
                (audioLogFile, "audio_debug.log"),
                (iniFile, "basara4.ini"),
                (configFile, "launcher.json"),
            ]
            for (src, name) in candidateLogs where fm.fileExists(atPath: src.path) {
                if let text = try? String(contentsOf: src, encoding: .utf8) {
                    try mask(text).write(to: stageDir.appendingPathComponent(name), atomically: true, encoding: .utf8)
                }
            }

            if let latestSession = latestTraceSession() {
                let traceLog = latestSession.appendingPathComponent("render_trace.log")
                if let text = try? String(contentsOf: traceLog, encoding: .utf8) {
                    try mask(text).write(to: stageDir.appendingPathComponent("render_trace.log"), atomically: true, encoding: .utf8)
                }
            }

            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            proc.arguments = ["-c", "-k", "--sequesterRsrc", "--keepParent", stageDir.path, zipURL.path]
            try proc.run()
            proc.waitUntilExit()

            if proc.terminationStatus == 0 {
                NSWorkspace.shared.activateFileViewerSelecting([zipURL])
                presentAlert(title: l10n.alertReportSavedTitle, message: l10n.alertReportSavedMsg(zipName))
            } else {
                presentAlert(title: "Error", message: "Failed to create zip archive (exit \(proc.terminationStatus)).")
            }
        } catch {
            presentAlert(title: "Error", message: error.localizedDescription)
        }
    }

    func loadNoticeText() -> String {
        let notice = bundleResourcesDir.appendingPathComponent("NOTICE.md")
        return (try? String(contentsOf: notice, encoding: .utf8)) ?? "Credits and licenses are in NOTICE.md."
    }
}
