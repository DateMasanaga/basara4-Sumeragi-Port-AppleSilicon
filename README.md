# Sengoku Basara 4 Sumeragi — macOS (Apple Silicon) Port

<div align="center">

![macOS](https://img.shields.io/badge/Platform-macOS%20Apple%20Silicon-000000?logo=apple)
![SwiftUI](https://img.shields.io/badge/Launcher-Native%20SwiftUI%20(.app)-F05138?logo=swift)
![Vulkan](https://img.shields.io/badge/Graphics-Vulkan%201.3%20(KosmicKrisp)-E10019?logo=vulkan)
![Languages](https://img.shields.io/badge/UI-EN%20%7C%20%E7%AE%80%E4%BD%93%E4%B8%AD%E6%96%87%20%7C%20%E7%B9%81%E9%AB%94%E4%B8%AD%E6%96%87-C9A24A)
![License](https://img.shields.io/badge/License-GPL%20v2.0%2B-blue.svg)

</div>

**English** | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md)

An open-source macOS (Apple Silicon) port and standalone native SwiftUI `.app` launcher for **Sengoku Basara 4 Sumeragi** (PlayStation 4, `CUSA01159`), built on top of [razzconnect/basara4-native-pc](https://github.com/razzconnect/basara4-native-pc) and macOS adaptations inspired by [Fleurat/SpartanPort-macOS](https://github.com/Fleurat/SpartanPort-macOS).

The original PS4 x86-64 game code executes natively via Rosetta 2 without traditional CPU emulation. PlayStation 4 system libraries are re-implemented in C/C++, audio runs through a custom software Ngs2 + LibAtrac9 engine on SDL3/CoreAudio, and AMD GCN shaders/draw calls are translated in real time to Vulkan 1.3 via Mesa's **KosmicKrisp** (Vulkan-on-Metal).

> **No copyrighted game files are included.** You must supply your own legally dumped, decrypted PS4 copy of *Sengoku Basara 4 Sumeragi* (`CUSA01159`).
>
> This is an independent open-source preservation project licensed under **GPL-2.0-or-later**. Not affiliated with Capcom or Sony Interactive Entertainment.

---

## Highlights

- **Standalone Native macOS `.app` Launcher**: Built in SwiftUI (`arm64`) with a self-contained runtime (`basara4-core`, `libspartanportgpu.dylib`, Mesa KosmicKrisp, SDL3, FFmpeg) — drag into `/Applications` and launch directly with no Homebrew or `python-tk` setup required.
- **Instant Trilingual UI**: Switch seamlessly between **English**, **简体中文 (Simplified Chinese)**, and **繁體中文 (Traditional Chinese)** at any time, automatically synced with the in-game overlay (`SPARTAN_UI_LANGUAGE`).
- **Portable App Data**: Saves, configuration (`launcher.json`, `basara4.ini`), shader cache, logs, and prepared game images live cleanly in `~/Library/Application Support/Sengoku Basara 4 Sumeragi` (with an optional one-click **Import Data…** tool for migrating from older installs).
- **Unlocked Frame Rates & Resolution Scaling**: Supports 360p–4K render presets (MT Framework 20px tile-aligned), 60 / 90 / 120 / 144 / 165 / 240 / Unlimited FPS memory patching, AMD FSR 1, RCAS sharpening, and up to 16x anisotropic filtering.
- **Patch / Update Manager (`.pkg`), GoldHEN Cheats, Extracted DLC & Input Mapping**: Built-in zero-dependency PS4 FPKG (`.pkg`) unpacker & non-destructive symlink overlay manager (for official v01.02 updates and mods, supporting both patched `eboot.bin` and `dvdroot_ps4/` assets without modifying the base dump), `CUSA01159` v01.02 cheats (credit: **Q8Despair**), extracted DLC scanner (with DLC `.pkg` auto-detection), plug-and-play SDL3 controller support (DualSense, DualShock 4, Xbox, Switch Pro), KBM Co-op mode, and interactive keyboard/mouse rebinding.
- **Crash Diagnostics & Privacy-Masked Reports**: Automatically detects fatal Vulkan/runtime errors and packages sanitized diagnostic `.zip` reports.

---

## System Requirements

| Component | Requirement |
|---|---|
| **Chip** | Apple Silicon (M1 or newer; Intel Macs are not supported) |
| **macOS** | macOS 26 (Tahoe) or newer (required by Mesa KosmicKrisp) |
| **Translation** | Rosetta 2 (`softwareupdate --install-rosetta --agree-to-license`) |
| **Memory & Storage** | 16 GB unified memory recommended, ~30 GB free disk space |
| **Game Files** | Your own legally dumped, decrypted PS4 `CUSA01159` folder (`eboot.bin`, `sce_module/`, `sce_sys/`) |

---

## Quick Start (Prebuilt `.app`)

1. Download **`Sengoku-Basara-4-Sumeragi-macOS-AppleSilicon-v1.0.3.dmg`** from the [Releases](https://github.com/DateMasanaga/basara4-Sumeragi-Port-AppleSilicon/releases) page.
2. Open the `.dmg` and drag **`Sengoku Basara 4 Sumeragi.app`** into **`Applications`**.
3. Clear macOS Gatekeeper quarantine once in Terminal (the open-source build uses ad-hoc signing):
   ```bash
   xattr -cr "/Applications/Sengoku Basara 4 Sumeragi.app"
   ```
4. Launch **Sengoku Basara 4 Sumeragi.app**, pick your preferred language (**English / 简体中文 / 繁體中文**), click **Browse…** to select your decrypted `CUSA01159` game folder, and click **PLAY**.
   - First launch automatically prepares the linked game image (~30–60 seconds). Subsequent launches start immediately.
   - Recommended initial settings on Apple Silicon: **720p** or **1080p Native**, **60 FPS**.

---

## In-Game Shortcuts

- **`` ` `` (grave/tilde)**, **Insert**, or controller **R3 + L2**: Toggle in-game overlay settings menu (FSR, sharpening, anisotropy, performance HUD, etc.)
- **Q / E** or **L1 / R1**: Switch tabs in the in-game menu
- **F12**: Save screenshot to `~/Library/Application Support/Sengoku Basara 4 Sumeragi/user/screenshots`
- **F11** *(when Tracer is enabled)*: Capture render trace & clean frame

---

## Building from Source (macOS Apple Silicon)

1. Install build tools via Homebrew:
   ```bash
   brew install cmake ninja glslang pkgconf boost llvm spirv-tools spirv-llvm-translator
   ```
2. Build x86-64 dependencies (Vulkan Loader, Mesa KosmicKrisp, SDL3, FFmpeg, Zydis; ~10–20 min, one-time):
   ```bash
   bash packaging/macos/build-deps.sh
   ```
3. Compile the macOS x86-64 native core and GPU library:
   ```bash
   bash build.sh
   ```
4. Bundle runtime dylibs into `bin/` and build the native SwiftUI `.app`:
   ```bash
   bash macos-app/build-app.sh
   ```
   Output: `Sengoku Basara 4 Sumeragi.app` in the repository root.

---

## Credits & License

- **Upstream Port**: [razzconnect/basara4-native-pc](https://github.com/razzconnect/basara4-native-pc) by **Razz**
- **macOS KosmicKrisp / Rosetta 2 Reference**: [Fleurat/SpartanPort-macOS](https://github.com/Fleurat/SpartanPort-macOS)
- **GPU Translation Core**: shadPS4 & Mesa KosmicKrisp
- **GoldHEN Cheats (`CUSA01159` 01.02)**: Q8Despair
- **License**: **GNU General Public License v2.0 or later** ([LICENSE](LICENSE)). Full third-party notices are in [NOTICE.md](NOTICE.md).
