import Foundation

enum DisplayMode: String, CaseIterable, Identifiable, Codable {
    case windowed
    case borderless
    case fullscreen

    var id: String { rawValue }
}

enum ResolutionPreset: String, CaseIterable, Identifiable, Codable {
    case p360 = "360p"
    case p480 = "480p"
    case p540 = "540p"
    case p720 = "720p"
    case p900 = "900p"
    case native = "native"
    case p1440 = "1440p"
    case p1800 = "1800p"
    case p4k = "4K"

    var id: String { rawValue }

    /// Exact MT Framework 20px-tile-aligned render size matching basara4_patches.py.
    var renderWidth: Int {
        switch self {
        case .p360: return 640
        case .p480: return 860   // ceil(854 / 20) * 20
        case .p540: return 960
        case .p720: return 1280
        case .p900: return 1600
        case .native: return 1920
        case .p1440: return 2560
        case .p1800: return 3200
        case .p4k: return 3840
        }
    }

    var renderHeight: Int {
        switch self {
        case .p360: return 360
        case .p480: return 480
        case .p540: return 540
        case .p720: return 720
        case .p900: return 900
        case .native: return 1080
        case .p1440: return 1440
        case .p1800: return 1800
        case .p4k: return 2160
        }
    }

    var isSubNative: Bool {
        renderWidth < 1920 && renderHeight < 1080
    }

    var isHighRes: Bool {
        self == .p1440 || self == .p1800 || self == .p4k
    }
}

enum FpsLimit: Int, CaseIterable, Identifiable, Codable {
    case fps60 = 60
    case fps90 = 90
    case fps120 = 120
    case fps144 = 144
    case fps165 = 165
    case fps240 = 240
    case unlimited = 0

    var id: Int { rawValue }
}

enum UpscalerMode: String, CaseIterable, Identifiable, Codable {
    case off
    case fsr1

    var id: String { rawValue }
}

enum AnisotropyLevel: Int, CaseIterable, Identifiable, Codable {
    case off = 0
    case x2 = 2
    case x4 = 4
    case x8 = 8
    case x16 = 16

    var id: Int { rawValue }
}

enum InputMode: String, CaseIterable, Identifiable, Codable {
    case controller
    case kbmCoop = "kbm_coop"

    var id: String { rawValue }
}

enum CheatOption: String, CaseIterable, Identifiable, Codable {
    case gold
    case specialCoin = "special_coin"
    case growthPoints = "growth_points"
    case weaponPoints = "weapon_points"
    case weaponRankPoints = "weapon_rank_points"

    var id: String { rawValue }

    static let author = "Q8Despair"
    static let sourceURL = "https://github.com/GoldHEN/GoldHEN_Cheat_Repository/blob/main/json/CUSA01159_01.02.json"
}

struct LauncherConfig: Codable {
    var game: String = ""
    var dlc_dir: String = ""
    var patches_dir: String = ""
    var disabled_patches: [String] = []
    var display_mode: String = DisplayMode.windowed.rawValue
    var vsync: Bool = true
    var fps_limit: Int = FpsLimit.fps60.rawValue
    var rcas: Bool = false
    var anisotropy: Int = AnisotropyLevel.x2.rawValue
    var resolution: String = ResolutionPreset.p720.rawValue
    var upscale: String = UpscalerMode.off.rawValue
    var audio_log: Bool = false
    var audio_wav: Bool = false
    var render_trace: Bool = false
    var gpu_index: Int = 0
    var keymap: [String: String] = [:]
    var mouse_camera: Bool = true
    var mouse_sens: Int = 100
    var cheats: [String] = []
    var input_mode: String = InputMode.controller.rawValue
    var language: String? = nil

    enum CodingKeys: String, CodingKey {
        case game, dlc_dir, patches_dir, disabled_patches, display_mode, vsync, fps_limit, rcas, anisotropy, resolution, upscale
        case audio_log, audio_wav, render_trace, gpu_index, keymap, mouse_camera, mouse_sens
        case cheats, input_mode, language
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        game = try c.decodeIfPresent(String.self, forKey: .game) ?? ""
        dlc_dir = try c.decodeIfPresent(String.self, forKey: .dlc_dir) ?? ""
        patches_dir = try c.decodeIfPresent(String.self, forKey: .patches_dir) ?? ""
        disabled_patches = try c.decodeIfPresent([String].self, forKey: .disabled_patches) ?? []
        display_mode = try c.decodeIfPresent(String.self, forKey: .display_mode) ?? DisplayMode.windowed.rawValue
        vsync = try c.decodeIfPresent(Bool.self, forKey: .vsync) ?? true
        fps_limit = try c.decodeIfPresent(Int.self, forKey: .fps_limit) ?? 60
        rcas = try c.decodeIfPresent(Bool.self, forKey: .rcas) ?? false
        anisotropy = try c.decodeIfPresent(Int.self, forKey: .anisotropy) ?? 2
        resolution = try c.decodeIfPresent(String.self, forKey: .resolution) ?? ResolutionPreset.p720.rawValue
        upscale = try c.decodeIfPresent(String.self, forKey: .upscale) ?? UpscalerMode.off.rawValue
        audio_log = try c.decodeIfPresent(Bool.self, forKey: .audio_log) ?? false
        audio_wav = try c.decodeIfPresent(Bool.self, forKey: .audio_wav) ?? false
        render_trace = try c.decodeIfPresent(Bool.self, forKey: .render_trace) ?? false
        gpu_index = try c.decodeIfPresent(Int.self, forKey: .gpu_index) ?? 0
        keymap = try c.decodeIfPresent([String: String].self, forKey: .keymap) ?? [:]
        mouse_camera = try c.decodeIfPresent(Bool.self, forKey: .mouse_camera) ?? true
        mouse_sens = try c.decodeIfPresent(Int.self, forKey: .mouse_sens) ?? 100
        cheats = try c.decodeIfPresent([String].self, forKey: .cheats) ?? []
        input_mode = try c.decodeIfPresent(String.self, forKey: .input_mode) ?? InputMode.controller.rawValue
        language = try c.decodeIfPresent(String.self, forKey: .language)
    }
}

enum KeymapDefaults {
    static let orderedKeys: [String] = [
        "square", "triangle", "cross", "circle",
        "l1", "r1", "r2", "l2",
        "touchpad", "options",
        "up", "down", "left", "right",
        "l3", "r3",
    ]

    static let bindings: [String: String] = [
        "square": "Mouse Left",
        "circle": "Mouse Right",
        "triangle": "Q",
        "cross": "Space",
        "l1": "Left Shift",
        "r1": "E",
        "r2": "F",
        "l2": "R",
        "touchpad": "Tab",
        "options": "Escape",
        "up": "Up",
        "down": "Down",
        "left": "Left",
        "right": "Right",
        "l3": "Z",
        "r3": "C",
    ]
}

struct DlcRecord: Identifiable {
    let id = UUID()
    let folderName: String
    let folderPath: URL
    let title: String
    let contentId: String
    let label: String
    let error: String?

    var isValid: Bool { error == nil }
}

struct PatchRecord: Identifiable, Equatable {
    var id: String { folderName }
    let folderName: String
    let folderPath: URL
    let title: String
    let titleId: String
    let appVer: String
    let contentId: String
    let category: String
    let fileCount: Int
    let hasEboot: Bool
    let isLooseMod: Bool
    let valid: Bool
    let error: String
    var enabled: Bool
}

struct PkgInspectInfo: Decodable {
    let ok: Bool
    let valid: Bool?
    let is_patch: Bool?
    let is_dlc: Bool?
    let pkg_size: UInt64?
    let content_id: String?
    let title_id: String?
    let title: String?
    let app_ver: String?
    let category: String?
    let dlc_label: String?
    let error: String?
}

struct CrashReportData: Identifiable {
    let id = UUID()
    let exitCode: Int32
    let exitHex: String
    let hints: [String]
    let detectedErrors: [String]
    let tailLines: String
}
