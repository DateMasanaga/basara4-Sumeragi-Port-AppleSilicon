import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case en = "en"
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        }
    }

    var shortName: String {
        switch self {
        case .en: return "EN"
        case .zhHans: return "简"
        case .zhHant: return "繁"
        }
    }

    /// Passed to SPARTAN_UI_LANGUAGE so the in-game overlay matches when supported.
    var spartanUiLanguage: String {
        switch self {
        case .en: return "en"
        case .zhHans: return "zh-CN"
        case .zhHant: return "zh-TW"
        }
    }

    static func systemDefault() -> AppLanguage {
        for preferred in Locale.preferredLanguages {
            let lower = preferred.lowercased()
            if lower.hasPrefix("zh-hant") || lower.hasPrefix("zh-tw") || lower.hasPrefix("zh-hk") || lower.hasPrefix("zh-mo") {
                return .zhHant
            }
            if lower.hasPrefix("zh") {
                return .zhHans
            }
            if lower.hasPrefix("en") {
                return .en
            }
        }
        return .en
    }
}

struct L10n {
    let lang: AppLanguage

    func t(_ en: String, _ sc: String, _ tc: String) -> String {
        switch lang {
        case .en: return en
        case .zhHans: return sc
        case .zhHant: return tc
        }
    }

    // MARK: - App & Branding
    var windowTitle: String {
        t(
            "Sengoku Basara 4 Sumeragi · macOS Launcher",
            "战国BASARA4 皇 · macOS 启动器",
            "戰國BASARA 4 皇 · macOS 啟動器"
        )
    }

    var gameWindowTitle: String {
        t(
            "Sengoku Basara 4 Sumeragi - Basara 4 macOS",
            "战国BASARA4 皇 - Basara 4 macOS",
            "戰國BASARA 4 皇 - Basara 4 macOS"
        )
    }

    var heroTitle: String {
        t("Sengoku Basara 4 Sumeragi", "战国BASARA4 皇", "戰國BASARA 4 皇")
    }

    var heroSubtitle: String {
        t("PlayStation 4 Native Port (Apple Silicon)", "Sengoku Basara 4 Sumeragi", "Sengoku Basara 4 Sumeragi")
    }

    var brandFooter: String {
        t("BASARA 4 MACOS", "BASARA 4 MACOS", "BASARA 4 MACOS")
    }

    var brandAuthor: String {
        t("Based on Basara 4 PC by Razz", "基于 Razz 的 Basara 4 PC 移植版", "基於 Razz 的 Basara 4 PC 移植版")
    }

    var languageLabel: String {
        t("Language", "界面语言", "介面語言")
    }

    // MARK: - Sidebar Buttons & Status
    var statusReady: String { t("Ready", "就绪", "就緒") }
    var statusStarting: String { t("Starting…", "正在启动…", "正在啟動…") }
    var statusLoadingDlc: String { t("Loading DLC profile…", "正在加载 DLC 配置…", "正在載入 DLC 設定…") }
    var statusBuildingPatches: String { t("Applying patches…", "正在生成内存补丁…", "正在產生記憶體修補…") }
    func statusApplyingGamePatches(_ count: Int) -> String {
        t(
            "Building patch overlay (\(count) patch\(count == 1 ? "" : "es"))…",
            "正在构建补丁叠加目录（\(count) 项补丁）…",
            "正在建置補丁疊加目錄（\(count) 項補丁）…"
        )
    }
    var statusGameClosed: String { t("Game closed.", "游戏已关闭。", "遊戲已關閉。") }
    var statusClosingGame: String {
        t(
            "Closing game and flushing logs… Click Force Stop if unresponsive.",
            "正在关闭游戏并写入日志… 如无响应请点击“强制停止”。",
            "正在關閉遊戲並寫入日誌… 若無回應請點擊「強制停止」。"
        )
    }
    var statusForcedStop: String { t("Game force-stopped.", "已强制停止游戏。", "已強制停止遊戲。") }

    func statusPreparing(step: Int, total: Int, name: String) -> String {
        t(
            "Preparing game image (\(step)/\(total)): \(name)…",
            "正在准备游戏镜像（\(step)/\(total)）：\(name)…",
            "正在準備遊戲映像（\(step)/\(total)）：\(name)…"
        )
    }

    func statusRunningNormal() -> String {
        t(
            "Running… (Press ` or Insert for in-game menu, F12 for screenshot)",
            "运行中…（按 ` 或 Insert 打开游戏内菜单，F12 截图）",
            "執行中…（按 ` 或 Insert 開啟遊戲內選單，F12 截圖）"
        )
    }

    func statusRunningTrace(sessionName: String?) -> String {
        if let name = sessionName {
            return t(
                "Running · tracing to render_traces/\(name) (F11 capture)…",
                "运行中 · 正在记录到 render_traces/\(name)（按 F11 捕获）…",
                "執行中 · 正在記錄至 render_traces/\(name)（按 F11 擷取）…"
            )
        }
        return t(
            "Running · tracing enabled (F11 capture)…",
            "运行中 · 渲染与音频追踪已开启（按 F11 捕获）…",
            "執行中 · 渲染與音訊追蹤已開啟（按 F11 擷取）…"
        )
    }

    func statusExitedWithError(_ hex: String) -> String {
        t(
            "Game exited unexpectedly (code \(hex)). See diagnostics.",
            "游戏异常退出（退出码 \(hex)），请查看诊断窗口。",
            "遊戲異常結束（結束碼 \(hex)），請檢視診斷視窗。"
        )
    }

    var playButton: String { t("PLAY", "开始游戏", "開始遊戲") }
    var preparingButton: String { t("PREPARING…", "正在准备…", "正在準備…") }
    var stopButton: String { t("Stop Game", "停止游戏", "停止遊戲") }
    var forceStopButton: String { t("Force Stop", "强制停止", "強制停止") }
    var importDataButton: String { t("Import Data…", "导入现有数据…", "匯入現有資料…") }
    var creditsButton: String { t("Credits", "致谢与社区", "致謝與社群") }

    // MARK: - Section: Game & Add-ons
    var sectionGame: String { t("Game & Add-ons", "游戏设置", "遊戲設定") }
    var gameFolderLabel: String { t("Game Folder", "游戏目录", "遊戲資料夾") }
    var gameFolderPlaceholder: String {
        t(
            "Select decrypted PS4 CUSA01159 folder (with eboot.bin)",
            "选择已解密的 PS4 游戏目录（包含 eboot.bin）",
            "選擇已解密的 PS4 遊戲資料夾（包含 eboot.bin）"
        )
    }
    var browseButton: String { t("Browse…", "浏览…", "瀏覽…") }
    var imageMissingEboot: String {
        t("No eboot.bin found in this folder.", "此目录中未找到 eboot.bin。", "此資料夾中找不到 eboot.bin。")
    }
    var imageReadyText: String {
        t("Prepared game image is ready.", "游戏镜像已就绪，可直接启动。", "遊戲映像已就緒，可直接啟動。")
    }
    var imageWillBuildText: String {
        t(
            "Game image will be prepared automatically on first launch (~30–60 s).",
            "首次启动时将自动构建游戏镜像（约 30–60 秒）；若 eboot.bin 变更将自动重建。",
            "首次啟動時將自動建置遊戲映像（約 30–60 秒）；若 eboot.bin 變更將自動重建。"
        )
    }
    var addonsLabel: String { t("Add-ons", "扩展内容", "擴充內容") }
    var cheatsButton: String { t("Cheats…", "作弊选项…", "作弊選項…") }
    var dlcButton: String { t("Manage DLC…", "DLC 管理…", "DLC 管理…") }
    var patchesButton: String { t("Patches…", "补丁管理…", "補丁管理…") }
    var rebuildImageButton: String { t("Rebuild Image", "重建镜像", "重建映像") }

    func cheatsActiveBadge(_ count: Int) -> String {
        t("\(count) active", "已启用 \(count) 项", "已啟用 \(count) 項")
    }

    func dlcReadyBadge(_ count: Int) -> String {
        t("\(count) DLC", "\(count) 个 DLC", "\(count) 個 DLC")
    }

    func patchesActiveBadge(_ count: Int) -> String {
        t("\(count) on", "已启用 \(count) 项", "已啟用 \(count) 項")
    }

    // MARK: - Section: Graphics & Display
    var sectionGraphics: String { t("Graphics & Display", "画面与显示", "畫面與顯示") }
    var displayModeLabel: String { t("Display Mode", "显示模式", "顯示模式") }
    var gpuLabel: String { t("Graphics Backend", "图形后端", "圖形後端") }
    var gpuAppleDesc: String {
        t("Apple Silicon GPU (Mesa KosmicKrisp / Vulkan 1.3 on Metal)", "Apple Silicon GPU（Mesa KosmicKrisp / Metal Vulkan 1.3）", "Apple Silicon GPU（Mesa KosmicKrisp / Metal Vulkan 1.3）")
    }
    var resolutionLabel: String { t("Render Resolution", "渲染分辨率", "渲染解析度") }
    var frameLimitLabel: String { t("Frame Limit", "帧率上限", "影格率上限") }
    var upscalingLabel: String { t("Upscaling", "超分辨率", "超解析度") }
    var anisotropyLabel: String { t("Anisotropic", "各向异性过滤", "非等向性過濾") }
    var vsyncToggle: String { t("VSync", "垂直同步 (VSync)", "垂直同步 (VSync)") }
    var rcasToggle: String { t("Sharpening (RCAS)", "画面锐化 (RCAS)", "畫面銳化 (RCAS)") }
    var tracerToggle: String { t("Tracer (Render & Audio Log)", "渲染与音频追踪", "渲染與音訊追蹤") }
    var wavToggle: String { t("+ WAV Audio Capture (Debug, up to 3 GB)", "+ WAV 音频录制（调试用，最大 3 GB）", "+ WAV 音訊錄製（除錯用，最大 3 GB）") }
    var saveReportButton: String { t("Save Report", "生成诊断报告", "產生診斷報告") }
    var openRenderLogButton: String { t("Render Log", "渲染日志", "渲染日誌") }
    var tracerHint: String {
        t("Press F11 in-game when a glitch occurs, then click Save Report.", "遇异常时按 F11 捕获，再点击生成诊断报告。", "遇異常時按 F11 擷取，再點擊產生診斷報告。")
    }
    var graphicsTips: String {
        t(
            "Native render resolution is 1080p. Enable FSR 1 when displaying above 1080p for sharper visuals. Setting Frame Limit above 60 unlocks the engine cap; VSync caps output to your display refresh rate.\nIn-game overlay menu: press ` (grave/tilde), Insert, or controller R3 + L2. Press F12 for screenshots.",
            "游戏原生以 1080p 渲染。当屏幕高于 1080p 时，开启 FSR 1 可提升清晰度。帧率上限高于 60 会自动解除引擎 60 帧锁定；垂直同步会将帧率限制在显示器刷新率。\n游戏内设置菜单：按键盘左上角 `（反引号）、Insert 键或手柄 R3 + L2；按 F12 截图。",
            "遊戲原生以 1080p 渲染。當螢幕高於 1080p 時，開啟 FSR 1 可提升清晰度。影格率上限高於 60 會自動解除引擎 60 FPS 鎖定；垂直同步會將影格率限制在顯示器更新率。\n遊戲內設定選單：按鍵盤左上角 `（反引號）、Insert 鍵或手把 R3 + L2；按 F12 截圖。"
        )
    }

    // MARK: - Section: Controller & Input
    var sectionInput: String { t("Controller, Input & Files", "手柄、输入与文件", "手把、輸入與檔案") }
    var inputModeLabel: String { t("Input Mode", "输入模式", "輸入模式") }
    var inputControllerTitle: String {
        t("Controller Mode (Pad 1 = P1, Pad 2 = P2)", "手柄模式（手柄 1 = P1，手柄 2 = P2）", "手把模式（手把 1 = P1，手把 2 = P2）")
    }
    var inputKbmCoopTitle: String {
        t("Keyboard & Mouse + Co-op (KBM = P1, Pad 1 = P2)", "键鼠双人（键鼠 = P1，手柄 1 = P2）", "鍵鼠雙人（鍵鼠 = P1，手把 1 = P2）")
    }
    var keymapButton: String { t("Keyboard & Mouse Bindings…", "键盘与鼠标按键设置…", "鍵盤與滑鼠按鍵設定…") }
    var openRunLogButton: String { t("Run Log", "运行日志", "執行日誌") }
    var openAudioLogButton: String { t("Audio Log", "音频日志", "音訊日誌") }
    var openCapturesButton: String { t("Captures", "截图与捕获", "截圖與擷取") }
    var openSavesButton: String { t("Save Data", "存档目录", "存檔資料夾") }
    var openDataDirButton: String { t("App Data Folder", "应用数据目录", "應用資料資料夾") }
    var padStatusDefault: String {
        t(
            "Standard controllers (DualSense, DualShock 4, Xbox, Switch Pro) work plug-and-play via SDL3.",
            "标准手柄（DualSense、DualShock 4、Xbox、Switch Pro）通过 SDL3 即插即用。",
            "標準手把（DualSense、DualShock 4、Xbox、Switch Pro）透過 SDL3 隨插即用。"
        )
    }
    var padStatusCustom: String {
        t(
            "Using custom controller mapping (user/gamepad_mapping.txt).",
            "当前正在使用自定义手柄映射（user/gamepad_mapping.txt）。",
            "目前正在使用自訂手把映射（user/gamepad_mapping.txt）。"
        )
    }
    var resetPadMapButton: String { t("Reset Custom Pad Map", "重置手柄映射", "重設手把映射") }

    // MARK: - Option Labels
    func displayModeName(_ mode: DisplayMode) -> String {
        switch mode {
        case .windowed: return t("Windowed", "窗口化", "視窗化")
        case .borderless: return t("Borderless", "无边框全屏", "無邊框全螢幕")
        case .fullscreen: return t("Fullscreen", "独占全屏", "獨佔全螢幕")
        }
    }

    func resolutionName(_ res: ResolutionPreset) -> String {
        let dims = "\(res.renderWidth) × \(res.renderHeight)"
        switch res {
        case .p360: return t("\(dims) (360p · Potato)", "\(dims)（360p · 极低配置）", "\(dims)（360p · 極低配備）")
        case .p480: return t("\(dims) (480p · Ultra Low)", "\(dims)（480p · 超低配置）", "\(dims)（480p · 超低配備）")
        case .p540: return t("\(dims) (540p · Low)", "\(dims)（540p · 低配模式）", "\(dims)（540p · 低配模式）")
        case .p720: return t("\(dims) (720p HD)", "\(dims)（720p 高清）", "\(dims)（720p 高畫質）")
        case .p900: return t("\(dims) (900p HD+)", "\(dims)（900p 高清+）", "\(dims)（900p 高畫質+）")
        case .native: return t("\(dims) (1080p Native)", "\(dims)（1080p 原生）", "\(dims)（1080p 原生）")
        case .p1440: return t("\(dims) (1440p 2K)", "\(dims)（1440p 2K）", "\(dims)（1440p 2K）")
        case .p1800: return t("\(dims) (1800p QHD+)", "\(dims)（1800p QHD+）", "\(dims)（1800p QHD+）")
        case .p4k: return t("\(dims) (4K UHD)", "\(dims)（4K 超高清）", "\(dims)（4K 超高畫質）")
        }
    }

    func fpsLimitName(_ fps: FpsLimit) -> String {
        switch fps {
        case .fps60: return t("60 FPS (Default)", "60 帧（游戏默认）", "60 FPS（遊戲預設）")
        case .fps90: return "90 FPS"
        case .fps120: return "120 FPS"
        case .fps144: return "144 FPS"
        case .fps165: return "165 FPS"
        case .fps240: return "240 FPS"
        case .unlimited: return t("Unlimited", "无限制", "無限制")
        }
    }

    func upscalerName(_ up: UpscalerMode) -> String {
        switch up {
        case .off: return t("Off (Standard)", "关闭（普通缩放）", "關閉（一般縮放）")
        case .fsr1: return t("AMD FSR 1 (Sharper)", "FSR 1（更锐利）", "FSR 1（更銳利）")
        }
    }

    func anisotropyName(_ aniso: AnisotropyLevel) -> String {
        switch aniso {
        case .off: return t("Off", "关闭", "關閉")
        default: return "\(aniso.rawValue)x"
        }
    }

    // MARK: - Cheats Sheet
    var cheatsTitle: String { t("GoldHEN Cheats · CUSA01159 (v01.02)", "GoldHEN 作弊选项 · CUSA01159 (01.02)", "GoldHEN 作弊選項 · CUSA01159 (01.02)") }
    var cheatsSubtitle: String {
        t(
            "Cheats by Q8Despair. Selected cheats take effect on the next launch and can be combined safely.",
            "作弊码作者：Q8Despair。勾选后将在下次启动游戏时生效，多项可同时开启且互不冲突。",
            "作弊碼作者：Q8Despair。勾選後將在下次啟動遊戲時生效，多項可同時開啟且互不衝突。"
        )
    }
    var cheatsSource: String { t("Source: GoldHEN Cheat Repository (GPL-3.0)", "来源：GoldHEN Cheat Repository (GPL-3.0)", "來源：GoldHEN Cheat Repository (GPL-3.0)") }
    var viewSourceButton: String { t("View Source", "查看来源", "檢視來源") }
    var clearAllButton: String { t("Clear All", "全部取消", "全部取消") }
    var cancelButton: String { t("Cancel", "取消", "取消") }
    var saveButton: String { t("Save", "保存", "儲存") }
    var closeButton: String { t("Close", "关闭", "關閉") }

    func cheatName(_ cheat: CheatOption) -> String {
        switch cheat {
        case .gold: return t("Infinite Gold (Koban)", "小判（金钱）不减", "小判（金錢）不減")
        case .specialCoin: return t("In-Battle Tenka Medals ×99999", "战斗中天货奖牌 ×99999", "戰鬥中天貨獎牌 ×99999")
        case .growthPoints: return t("Infinite Growth Points (×10)", "强化印笼不减（×10）", "強化印籠不減（×10）")
        case .weaponPoints: return t("Infinite Weapon Upgrade Points (×10)", "武器强化点不减（×10）", "武器強化點不減（×10）")
        case .weaponRankPoints: return t("Infinite Weapon Rarity Points", "武器稀有度点数不减", "武器稀有度點數不減")
        }
    }

    // MARK: - DLC Sheet
    var dlcTitle: String { t("Extracted Basara 4 DLC Manager", "已解包的战国BASARA4 皇 DLC 管理", "已解包的戰國BASARA 4 皇 DLC 管理") }
    var dlcFolderLabel: String { t("DLC Directory", "DLC 目录", "DLC 資料夾") }
    var dlcColFolder: String { t("Folder", "目录名", "資料夾名稱") }
    var dlcColTitle: String { t("Title", "DLC 名称", "DLC 名稱") }
    var dlcColContentId: String { t("Content ID", "内容 ID", "內容 ID") }
    var dlcColStatus: String { t("Status", "状态", "狀態") }
    var dlcStatusReady: String { t("Ready", "就绪", "就緒") }
    var dlcChooseFolder: String { t("Choose Folder…", "选择目录…", "選擇資料夾…") }
    var dlcOpenFolder: String { t("Reveal in Finder", "在访达中打开", "在 Finder 中打開") }
    var dlcRefresh: String { t("Refresh", "刷新", "重新整理") }
    var dlcEmpty: String {
        t(
            "No extracted DLC found in this folder. Each add-on should be in its own subfolder containing sce_sys/param.sfo.",
            "此目录中未找到已解包的 DLC。每个 DLC 需解压为独立子目录并包含 sce_sys/param.sfo。",
            "此資料夾中找不到已解包的 DLC。每個 DLC 需解壓為獨立子資料夾並包含 sce_sys/param.sfo。"
        )
    }

    func dlcSummary(ready: Int, invalid: Int) -> String {
        if invalid > 0 {
            return t(
                "\(ready) DLC ready (loaded on next launch)  ·  \(invalid) need attention",
                "已有 \(ready) 个 DLC 就绪（下次启动生效）  ·  \(invalid) 个需检查",
                "已有 \(ready) 個 DLC 就緒（下次啟動生效）  ·  \(invalid) 個需檢查"
            )
        }
        return t(
            "\(ready) DLC ready (loaded on next launch)",
            "已有 \(ready) 个 DLC 就绪（下次启动游戏时生效）",
            "已有 \(ready) 個 DLC 就緒（下次啟動遊戲時生效）"
        )
    }

    // MARK: - Patches Sheet (.pkg / Updates)
    var patchesTitle: String {
        t("Patch / Update Manager (.pkg) · CUSA01159", "补丁 / 更新管理 (.pkg) · CUSA01159", "補丁 / 更新管理 (.pkg) · CUSA01159")
    }
    var patchesFolderLabel: String { t("Patches Folder", "补丁目录", "補丁資料夾") }
    var patchesColOn: String { t("On", "启用", "啟用") }
    var patchesColName: String { t("Patch Name", "补丁名称", "補丁名稱") }
    var patchesColVer: String { t("Ver", "版本", "版本") }
    var patchesColFiles: String { t("Files", "文件数", "檔案數") }
    var patchesColEboot: String { t("eboot", "eboot", "eboot") }
    var patchesColStatus: String { t("Status", "状态", "狀態") }
    var patchesEbootYes: String { t("eboot+assets", "含 eboot", "含 eboot") }
    var patchesEbootNo: String { t("Assets only", "仅资源", "僅資源") }
    var patchesStatusEnabled: String { t("Enabled", "已启用", "已啟用") }
    var patchesStatusDisabled: String { t("Disabled", "已禁用", "已停用") }
    var patchesImportPkgButton: String { t("Import .pkg…", "导入 .pkg 补丁…", "匯入 .pkg 補丁…") }
    var patchesImportFolderButton: String { t("Import Folder…", "导入文件夹…", "匯入資料夾…") }
    var patchesRemoveButton: String { t("Remove", "移除", "移除") }
    var patchesEmpty: String {
        t(
            "No patches installed. Click \"Import .pkg…\" to unpack PS4 update packages (e.g. official v01.02) or mods without modifying your base game folder.",
            "尚未导入补丁。点击「导入 .pkg 补丁…」即可直接解包 PS4 官方更新包（如 v01.02）或 Mod，且不会修改原版游戏目录。",
            "尚未匯入補丁。點擊「匯入 .pkg 補丁…」即可直接解包 PS4 官方更新包（如 v01.02）或 Mod，且不會修改原版遊戲資料夾。"
        )
    }
    func patchesSummary(enabled: Int, total: Int, invalid: Int) -> String {
        if invalid > 0 {
            return t(
                "\(enabled) enabled (\(total) total, \(invalid) invalid) · Zero-copy symlink overlay (base game untouched)",
                "已启用 \(enabled) 项补丁（共 \(total) 项，\(invalid) 项无效）· 零拷贝软链覆盖（不修改原版本体）",
                "已啟用 \(enabled) 項補丁（共 \(total) 項，\(invalid) 項無效）· 零拷貝軟連結覆蓋（不修改原版主程式）"
            )
        }
        return t(
            "\(enabled) enabled (\(total) total) · Zero-copy symlink overlay (supports patched eboot.bin & assets)",
            "已启用 \(enabled) 项补丁（共 \(total) 项）· 零拷贝软链覆盖（支持补丁 eboot.bin 与资源更新）",
            "已啟用 \(enabled) 項補丁（共 \(total) 項）· 零拷貝軟連結覆蓋（支援補丁 eboot.bin 與資源更新）"
        )
    }
    func patchesExtracting(_ pct: Int, _ item: String) -> String {
        t("Extracting .pkg (\(pct)%): \(item)", "正在解包 .pkg (\(pct)%)：\(item)", "正在解包 .pkg (\(pct)%)：\(item)")
    }
    var patchesExtractingWait: String {
        t("Extracting .pkg patch, please wait…", "正在解包 .pkg 补丁，请稍候…", "正在解包 .pkg 補丁，請稍候…")
    }
    var patchesInvalidPkgTitle: String { t("Invalid PKG File", "无效的 PKG 文件", "無效的 PKG 檔案") }
    var patchesInvalidFolderTitle: String { t("Invalid Patch Folder", "无效的补丁目录", "無效的補丁資料夾") }
    var patchesInvalidFolderMsg: String {
        t(
            "Selected folder does not contain sce_sys/param.sfo, dvdroot_ps4/, or eboot.bin.",
            "所选文件夹中未找到 sce_sys/param.sfo、dvdroot_ps4/ 目录或 eboot.bin。",
            "所選資料夾中找不到 sce_sys/param.sfo、dvdroot_ps4/ 資料夾或 eboot.bin。"
        )
    }
    var patchesMissingToolMsg: String {
        t(
            "Bundled patch tool (basara4-patch-tool) is missing from the app bundle.",
            "应用包内缺少补丁工具（basara4-patch-tool）。",
            "應用程式封裝內缺少補丁工具（basara4-patch-tool）。"
        )
    }
    var patchesDlcDetectedTitle: String { t("DLC Package Detected", "检测到 DLC 包", "偵測到 DLC 套件") }
    func patchesDlcDetectedMsg(_ tid: String) -> String {
        t(
            "This .pkg is a DLC package (CATEGORY=ac, for \(tid)). Extract it directly into your DLC folder?",
            "该 .pkg 是 DLC 包（CATEGORY=ac，适用于 \(tid)）。是否直接解包到当前 DLC 目录？",
            "此 .pkg 為 DLC 套件（CATEGORY=ac，適用於 \(tid)）。是否直接解包至目前的 DLC 資料夾？"
        )
    }
    var patchesDlcImportedTitle: String { t("DLC Imported", "DLC 导入成功", "DLC 匯入成功") }
    func patchesDlcImportedMsg(_ folderName: String) -> String {
        t(
            "Extracted DLC into your DLC folder (\(folderName)). Open \"Manage DLC…\" to verify it.",
            "已解包到 DLC 目录（\(folderName)），可在「DLC 管理…」中查看确认。",
            "已解包至 DLC 資料夾（\(folderName)），可在「DLC 管理…」中檢視確認。"
        )
    }
    var patchesMismatchTitle: String { t("Title ID Mismatch", "Title ID 不匹配提醒", "Title ID 不符提醒") }
    func patchesMismatchMsg(_ pkgTid: String, _ expectedTid: String) -> String {
        t(
            "This patch targets \(pkgTid), while your current game is \(expectedTid). Import it anyway?",
            "该补丁适用于 \(pkgTid)，而当前游戏为 \(expectedTid)。是否仍要导入？",
            "此補丁適用於 \(pkgTid)，而目前遊戲為 \(expectedTid)。是否仍要匯入？"
        )
    }
    var patchesImportAnywayButton: String { t("Import Anyway", "继续导入", "繼續匯入") }
    var patchesConfirmRemoveTitle: String { t("Remove Patch?", "确认移除补丁？", "確認移除補丁？") }
    func patchesConfirmRemoveMsg(_ name: String) -> String {
        t(
            "Remove \"\(name)\"? Only the unpacked patch copy is deleted; your base game folder is never touched.",
            "确定要移除补丁「\(name)」吗？（仅删除解包后的补丁副本，不影响原版游戏目录）",
            "確定要移除補丁「\(name)」嗎？（僅刪除解包後的補丁副本，不影響原版遊戲資料夾）"
        )
    }
    var patchesImportFailedTitle: String { t("Patch Import Failed", "补丁导入失败", "補丁匯入失敗") }

    // MARK: - Keymap Sheet
    var keymapTitle: String { t("Keyboard & Mouse Bindings", "键盘与鼠标按键设置", "鍵盤與滑鼠按鍵設定") }
    var keymapSubtitle: String {
        t(
            "Click any binding button on the right, then press a keyboard key or mouse button to rebind.",
            "点击右侧按键框后，按下键盘按键或鼠标按键即可重新绑定。",
            "點擊右側按鍵框後，按下鍵盤按鍵或滑鼠按鍵即可重新綁定。"
        )
    }
    var mouseCameraToggle: String { t("Enable Mouse Camera (Right Stick)", "启用鼠标视角控制（右摇杆）", "啟用滑鼠視角控制（右類比搖桿）") }
    var sensitivityLabel: String { t("Sensitivity", "灵敏度", "靈敏度") }
    var pressAKeyPrompt: String { t("[ PRESS A KEY… ]", "[ 请按下按键… ]", "[ 請按下按鍵… ]") }
    var wasdNotice: String {
        t(
            "Movement is fixed to W, A, S, D keys; mouse movement controls the right stick camera.",
            "角色移动固定为 W、A、S、D 键，鼠标移动对应右摇杆视角。",
            "角色移動固定為 W、A、S、D 鍵，滑鼠移動對應右類比搖桿視角。"
        )
    }
    var resetDefaultsButton: String { t("Reset Defaults", "恢复默认按键", "恢復預設按鍵") }

    func actionLabel(_ key: String) -> (String, String) {
        switch key {
        case "square": return (t("Normal Attack", "普通攻击", "普通攻擊"), t("Square □", "方块 □", "方塊 □"))
        case "triangle": return (t("Primary Skill (Arts 1)", "固有技 1（主要技能）", "固有技 1（主要技能）"), t("Triangle △", "三角 △", "三角 △"))
        case "cross": return (t("Jump", "跳跃", "跳躍"), t("Cross ×", "叉号 ×", "叉號 ×"))
        case "circle": return (t("BASARA Art (Ultimate)", "BASARA 技（奥义）", "BASARA 技（奧義）"), t("Circle ○", "圆圈 ○", "圓圈 ○"))
        case "l1": return (t("Guard / Evade / Dash", "防御 / 回避 / 冲刺", "防禦 / 迴避 / 衝刺"), "L1")
        case "r1": return (t("Secondary Skill (Arts 2)", "固有技 2（附加技能）", "固有技 2（附加技能）"), "R1")
        case "r2": return (t("Super Art / Special Action", "固有奥义 / 角色固有动作", "固有奧義 / 角色固有動作"), "R2")
        case "l2": return (t("Sengoku Drive / Burst", "战国创世 / 粹之至（爆发）", "戰國創世 / 粹之至（爆發）"), "L2")
        case "touchpad": return (t("Taunt / Provoke", "挑衅", "挑釁"), t("Touchpad", "触摸板", "觸控板"))
        case "options": return (t("Pause / Menu", "暂停 / 游戏内菜单", "暫停 / 遊戲內選單"), "Options")
        case "up": return (t("D-Pad Up", "十字键 上（指令 / 导航）", "十字鍵 上（指令 / 導覽）"), t("D-Pad Up", "十字键 上", "十字鍵 上"))
        case "down": return (t("D-Pad Down", "十字键 下（指令 / 导航）", "十字鍵 下（指令 / 導覽）"), t("D-Pad Down", "十字键 下", "十字鍵 下"))
        case "left": return (t("D-Pad Left", "十字键 左（指令 / 导航）", "十字鍵 左（指令 / 導覽）"), t("D-Pad Left", "十字键 左", "十字鍵 左"))
        case "right": return (t("D-Pad Right", "十字键 右（指令 / 导航）", "十字鍵 右（指令 / 導覽）"), t("D-Pad Right", "十字键 右", "十字鍵 右"))
        case "l3": return (t("L3 Button", "L3 按键", "L3 按鍵"), "L3")
        case "r3": return (t("R3 / Lock-On", "R3 按键 / 锁定目标", "R3 按鍵 / 鎖定目標"), "R3")
        default: return (key, key)
        }
    }

    // MARK: - Import Data Sheet
    var importTitle: String { t("Import Existing Data", "导入现有数据与存档", "匯入現有資料與存檔") }
    var importSubtitle: String {
        t(
            "Migrate saves, settings, DLC, or prepared game images from an existing Sengoku Basara 4 Sumeragi folder into this standalone app.",
            "从现有的《战国BASARA4 皇》目录导入存档、配置、DLC 或已构建的游戏镜像到此独立 .app 中。",
            "從現有的《戰國BASARA 4 皇》資料夾匯入存檔、設定、DLC 或已建置的遊戲映像至此獨立 .app 中。"
        )
    }
    var importSourceLabel: String { t("Source Folder", "源文件夹", "來源資料夾") }
    var importOptConfig: String { t("Launcher settings, INI & controller mapping (launcher.json, basara4.ini)", "启动器配置、INI 与手柄映射（launcher.json、basara4.ini）", "啟動器設定、INI 與手把映射（launcher.json、basara4.ini）") }
    var importOptSaves: String { t("Save data & trophies (user/savedata, trophies)", "游戏存档与奖杯数据（user/savedata、trophies）", "遊戲存檔與獎盃資料（user/savedata、trophies）") }
    var importOptDlcCopy: String { t("Copy DLC folder into Application Support (fully portable)", "复制 DLC 文件到应用数据目录（完全独立便携）", "複製 DLC 檔案至應用資料資料夾（完全獨立可攜）") }
    var importOptDlcLink: String { t("Reference existing DLC folder in place (no extra disk space)", "直接引用源目录中的 DLC 路径（不占用额外磁盘空间）", "直接參照來源資料夾中的 DLC 路徑（不佔用額外空間）") }
    var importOptOut: String { t("Prepared game image (out/ · skips 30–60 s rebuild on first play)", "已构建的游戏镜像（out/ · 首次启动免等待 30–60 秒重建）", "已建置的遊戲映像（out/ · 首次啟動免等待 30–60 秒重建）") }
    var importStartButton: String { t("Import Selected", "开始导入", "開始匯入") }
    var importNothingDetected: String {
        t("No user/ or out/ folder found in the selected path.", "所选目录中未检测到 user/ 或 out/ 文件夹。", "所選資料夾中未偵測到 user/ 或 out/ 資料夾。")
    }

    // MARK: - Crash & Diagnostics Sheet
    var crashTitle: String { t("Crash Diagnostics", "崩溃诊断", "當機診斷") }
    func crashHeadline(_ hex: String) -> String {
        t("Game terminated unexpectedly (Exit Code \(hex))", "游戏意外中止（退出码 \(hex)）", "遊戲意外中止（結束碼 \(hex)）")
    }
    var crashHelpText: String {
        t(
            "Click \"Save Report\" to package your hardware info, settings, and masked logs into a ZIP archive for troubleshooting.",
            "点击“生成诊断报告”可将配置、日志与硬件信息打包为压缩文件（自动脱敏用户名与路径），便于排查问题。",
            "點擊「產生診斷報告」可將設定、日誌與硬體資訊打包為壓縮檔（自動隱藏帳號與路徑），便於排查問題。"
        )
    }
    var detectedErrorsHeading: String { t("Detected Log Signatures", "日志错误摘要", "日誌錯誤摘要") }
    var logTailHeading: String { t("Last Log Lines", "日志末尾记录", "日誌末尾記錄") }

    // MARK: - Credits Sheet
    var creditsTitle: String { t("Credits & Community", "致谢与社区", "致謝與社群") }
    var creditsLinksHeading: String { t("Community & Links", "社区与官方渠道", "社群與官方管道") }
    var supportAuthorButton: String { t("Support Razz", "支持原作者", "支持原作者") }

    // MARK: - Alerts & Warnings
    var alertCannotStart: String { t("Cannot Start Game", "无法启动游戏", "無法啟動遊戲") }
    var alertSelectGame: String {
        t("Please select a decrypted PS4 game folder containing eboot.bin.", "请先选择包含 eboot.bin 的已解密游戏目录。", "請先選擇包含 eboot.bin 的已解密遊戲資料夾。")
    }
    var alertMissingCore: String {
        t("Bundled runtime executable (basara4-core) is missing from the app bundle.", "应用包内缺少核心运行程序（basara4-core）。", "應用程式封裝內缺少核心執行檔（basara4-core）。")
    }
    var alertMissingPython: String {
        t(
            "Python 3 is required to prepare the game image and patches, but no python3 binary was found. Install Xcode Command Line Tools (xcode-select --install) or Homebrew Python.",
            "构建游戏镜像与内存补丁需要 Python 3，但未在系统中找到 python3。请安装 Xcode Command Line Tools（xcode-select --install）或 Homebrew Python。",
            "建置遊戲映像與記憶體修補需要 Python 3，但系統中找不到 python3。請安裝 Xcode Command Line Tools（xcode-select --install）或 Homebrew Python。"
        )
    }
    var alertWavTitle: String { t("WAV Audio Capture", "WAV 音频录制", "WAV 音訊錄製") }
    var alertWavMessage: String {
        t(
            "WAV capture writes uncompressed audio mixes to user/audio_wav (~70 MB/min, up to 3 GB per session). Enable only when troubleshooting audio issues. It turns off automatically after one launch and also enables Tracer. Continue?",
            "开启 WAV 音频录制后，游戏会将混音与长语音以无损格式保存到 user/audio_wav（每分钟约 70 MB，单次最高 3 GB）。仅建议排查音频问题时开启，本次启动后会自动关闭，并同时开启追踪日志。确认启用吗？",
            "開啟 WAV 音訊錄製後，遊戲會將混音與長語音以無損格式儲存至 user/audio_wav（每分鐘約 70 MB，單次最高 3 GB）。僅建議排查音訊問題時開啟，本次啟動後會自動關閉，並同時開啟追蹤日誌。確認啟用嗎？"
        )
    }
    var alertEnable: String { t("Enable", "启用", "啟用") }
    var alertNoLogTitle: String { t("Log Not Found", "暂无日志", "尚無日誌") }
    var alertNoRunLog: String { t("No run log exists yet. Start the game once first.", "暂无运行日志，请先启动一次游戏。", "尚無執行日誌，請先啟動一次遊戲。") }
    var alertNoAudioLog: String { t("No audio log exists yet. Enable Tracer and start the game first.", "暂无音频日志。请先勾选“渲染与音频追踪”再启动游戏。", "尚無音訊日誌。請先勾選「渲染與音訊追蹤」再啟動遊戲。") }
    var alertNoRenderLog: String { t("No render trace log exists yet. Enable Tracer and start the game first.", "暂无渲染追踪日志。请先勾选“渲染与音频追踪”再启动游戏。", "尚無渲染追蹤日誌。請先勾選「渲染與音訊追蹤」再啟動遊戲。") }
    var alertReportSavedTitle: String { t("Report Saved", "诊断报告已保存", "診斷報告已儲存") }
    func alertReportSavedMsg(_ filename: String) -> String {
        t(
            "Saved to user/reports/\(filename) and revealed in Finder.\n\nPersonal account names and local paths have been masked automatically.",
            "已保存为 user/reports/\(filename)，并在访达中定位该文件。\n\n账户名与本地路径已自动脱敏处理。",
            "已儲存為 user/reports/\(filename)，並在 Finder 中顯示該檔案。\n\n帳號名稱與本機路徑已自動進行隱私遮罩。"
        )
    }
    var alertRebuildConfirmTitle: String { t("Rebuild Game Image?", "重新构建游戏镜像？", "重新建置遊戲映像？") }
    var alertRebuildConfirmMsg: String {
        t(
            "This clears the cached prepared image in out/ so it will be freshly regenerated from eboot.bin on the next launch. Your saves and settings are untouched.",
            "此操作将清除 out/ 中已缓存的镜像文件，下次启动时会从 eboot.bin 重新构建。你的存档与设置不受影响。",
            "此操作將清除 out/ 中已快取的映像檔，下次啟動時會從 eboot.bin 重新建置。您的存檔與設定不受影響。"
        )
    }
    var alertRebuildAction: String { t("Clear & Rebuild Next Launch", "清除并在下次启动重建", "清除並在下次啟動重建") }
    var alertQuitRunningTitle: String { t("Game Is Running", "游戏正在运行", "遊戲正在執行") }
    var alertQuitRunningMsg: String {
        t("Stop the running game and quit the launcher?", "是否停止正在运行的游戏并退出启动器？", "是否停止正在執行的遊戲並結束啟動器？")
    }
    var alertStopAndQuit: String { t("Stop & Quit", "停止并退出", "停止並結束") }
    var alertImportDoneTitle: String { t("Import Complete", "导入完成", "匯入完成") }
    var alertOk: String { t("OK", "好", "好") }
    var alertFpsFallback: String {
        t(
            "Frame limiter signature was not found in this eboot.bin; kept at 60 FPS.",
            "此版本 eboot.bin 未找到锁帧补丁特征，已保持 60 帧。",
            "此版本 eboot.bin 未找到鎖幀修補特徵，已維持 60 FPS。"
        )
    }

    // Hardware crash hints
    var hintOutOfMem: String {
        t(
            "System memory exhausted: Close memory-heavy apps and try again.",
            "系统内存不足：可用内存不足以分配游戏运行空间，建议关闭其他占用内存较大的程序后重试。",
            "系統記憶體不足：可用記憶體不足以分配遊戲空間，建議關閉其他佔用記憶體較大的程式後重試。"
        )
    }
    var hintOutOfVram: String {
        t(
            "GPU memory exhausted: Lower resolution to 540p or 720p, turn off upscaling, and close GPU-heavy apps.",
            "显存或统一图形内存不足：建议在启动器中将分辨率降至 540p 或 720p，关闭超分辨率后重试。",
            "顯示記憶體或統一圖形記憶體不足：建議在啟動器中將解析度降至 540p 或 720p，關閉超解析度後重試。"
        )
    }
    var hintVulkan: String {
        t(
            "Vulkan 1.3 / KosmicKrisp initialization failed: Make sure you are running on Apple Silicon with macOS 26 (Tahoe) or newer.",
            "Vulkan 1.3 / KosmicKrisp 初始化失败：请确认使用 Apple Silicon Mac 且系统为 macOS 26 (Tahoe) 或更新版本。",
            "Vulkan 1.3 / KosmicKrisp 初始化失敗：請確認使用 Apple Silicon Mac 且系統為 macOS 26 (Tahoe) 或更新版本。"
        )
    }
    var hintDeviceLost: String {
        t(
            "GPU Device Lost / driver timeout: Lower resolution to 720p and disable upscaling.",
            "图形设备断开（GPU Device Lost / 驱动超时）：建议将分辨率降至 720p 并关闭超分辨率后重试。",
            "圖形裝置中斷連線（GPU Device Lost / 驅動逾時）：建議將解析度降至 720p 並關閉超解析度後重試。"
        )
    }
    var hintPipeline: String {
        t(
            "Vulkan shader/pipeline compilation failed: Try adjusting graphics options or clearing user/shader cache.",
            "Vulkan 着色器/管线编译失败：尝试调整画面选项或清理着色器缓存。",
            "Vulkan 著色器/管線編譯失敗：請嘗試調整畫面選項或清理著色器快取。"
        )
    }
    var hintRosetta: String {
        t(
            "Rosetta 2 / CPU instruction requirement: Ensure Rosetta 2 is installed (softwareupdate --install-rosetta).",
            "Rosetta 2 或 CPU 指令集检测异常：请确认已安装 Rosetta 2（softwareupdate --install-rosetta）。",
            "Rosetta 2 或 CPU 指令集偵測異常：請確認已安裝 Rosetta 2（softwareupdate --install-rosetta）。"
        )
    }
}
