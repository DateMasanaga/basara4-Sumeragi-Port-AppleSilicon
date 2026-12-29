# 《戰國 BASARA 4 皇》macOS（Apple Silicon）原生移植版

<div align="center">

![macOS](https://img.shields.io/badge/Platform-macOS%20Apple%20Silicon-000000?logo=apple)
![SwiftUI](https://img.shields.io/badge/Launcher-Native%20SwiftUI%20(.app)-F05138?logo=swift)
![Vulkan](https://img.shields.io/badge/Graphics-Vulkan%201.3%20(KosmicKrisp)-E10019?logo=vulkan)
![Languages](https://img.shields.io/badge/UI-EN%20%7C%20%E7%AE%80%E4%BD%93%E4%B8%AD%E6%96%87%20%7C%20%E7%B9%81%E9%AB%94%E4%B8%AD%E6%96%87-C9A24A)
![License](https://img.shields.io/badge/License-GPL%20v2.0%2B-blue.svg)

</div>

[English](README.md) | [简体中文](README.zh-CN.md) | **繁體中文**

《戰國 BASARA 4 皇》（PlayStation 4，`CUSA01159`）的開源 macOS（Apple Silicon）原生移植版與獨立原生 SwiftUI `.app` 啟動器。

遊戲原有的 PS4 x86-64 程式碼在 Apple Silicon Mac 上透過 Rosetta 2 直接執行，無需傳統 CPU 模擬；PS4 系統函式庫以原生 C/C++ 逐函式重新實作，音訊透過軟體 Ngs2 + LibAtrac9 經 SDL3/CoreAudio 輸出，GPU 渲染指令透過 Mesa **KosmicKrisp**（Vulkan-on-Metal）即時轉換為 Vulkan 1.3。

> **不包含任何受版權保護的遊戲檔案。** 您必須自行提供從 PlayStation 4 主機合法擷取的已解密遊戲資料夾（測試版本：`CUSA01159`）。
>
> 本專案源自 Razz 的開源專案 [razzconnect/basara4-native-pc](https://github.com/razzconnect/basara4-native-pc)，macOS 適配參考自 [Fleurat/SpartanPort-macOS](https://github.com/Fleurat/SpartanPort-macOS)。與 Capcom 或 Sony Interactive Entertainment 無任何關聯。

---

## 核心特色

- **獨立原生 SwiftUI `.app` 啟動器**：原生 `arm64` 介面內建完整執行環境（`basara4-core`、`libspartanportgpu.dylib`、Mesa KosmicKrisp、SDL3、FFmpeg），可直接拖入「應用程式」雙擊啟動，無需安裝 Homebrew 或 `python-tk`。
- **英 / 簡 / 繁三語即時切換**：支援在介面與選單列一鍵切換 **English**、**简体中文**、**繁體中文**，並自動同步遊戲內疊加層語言（`SPARTAN_UI_LANGUAGE`）。
- **獨立可攜資料目錄**：存檔、設定、著色器快取、日誌與建置映像儲存於 `~/Library/Application Support/Sengoku Basara 4 Sumeragi`（並提供選用的 **匯入現有資料…** 功能供舊版玩家遷移，新玩家直接跳過即可）。
- **高影格率與解析度自訂**：支援 360p–4K 渲染解析度（MT Framework 20px tile 對齊）、60 / 90 / 120 / 144 / 165 / 240 / 無限制影格率解鎖修補、AMD FSR 1、RCAS 銳化與最高 16x 非等向性過濾。
- **補丁 / 更新管理（`.pkg`）、作弊選項、DLC 管理與輸入設定**：內建零相依 PS4 FPKG（`.pkg`）解包器與無損軟連結覆蓋管理器（支援官方 v01.02 更新包與 Mod，完整支援補丁 `eboot.bin` 與 `dvdroot_ps4/` 資源更新且不修改原版遊戲資料夾）、`CUSA01159` 01.02 版 GoldHEN 作弊選項（作者：**Q8Despair**）、已解包 DLC 掃描器（自動偵測 DLC `.pkg`）、主流手把隨插即用（DualSense / DualShock 4 / Xbox / Switch Pro）、鍵鼠雙人模式與即時鍵鼠按鍵重映射。
- **當機診斷與隱私遮罩報告**：遊戲異常結束時自動分析日誌並產生自動遮罩帳號與路徑的診斷 `.zip` 壓縮檔。

---

## 系統需求

| 項目 | 需求 |
|---|---|
| **晶片** | Apple Silicon（M1 或更新機型；不支援 Intel Mac） |
| **作業系統** | macOS 26 (Tahoe) 或更新版本（Mesa KosmicKrisp 驅動需求） |
| **轉譯環境** | Rosetta 2（`softwareupdate --install-rosetta --agree-to-license`） |
| **記憶體與儲存空間** | 建議 16 GB 統一記憶體，約 30 GB 可用磁碟空間 |
| **遊戲檔案** | 合法擷取的已解密 PS4《戰國 BASARA 4 皇》（`CUSA01159`）資料夾（含 `eboot.bin`、`sce_module/`、`sce_sys/`） |

---

## 快速開始（直接下載 `.app`）

1. 前往 [Releases](https://github.com/DateMasanaga/basara4-Sumeragi-Port-AppleSilicon/releases) 頁面下載 **`Sengoku-Basara-4-Sumeragi-macOS-AppleSilicon-v1.0.3.dmg`**。
2. 雙擊開啟 `.dmg`，將 **`Sengoku Basara 4 Sumeragi.app`** 拖入 **`Applications（應用程式）`**。
3. 由於開源建置採用本機 ad-hoc 簽章（未經 Apple 公證），首次開啟前請在終端機執行一次移除隔離屬性指令：
   ```bash
   xattr -cr "/Applications/Sengoku Basara 4 Sumeragi.app"
   ```
4. 雙擊啟動 **Sengoku Basara 4 Sumeragi.app**，於左側選擇介面語言（**English / 简体中文 / 繁體中文**），點擊 **瀏覽…** 選擇已解密的 `CUSA01159` 遊戲資料夾，再點擊 **開始遊戲**。
   - 首次啟動會自動於應用資料目錄建置連結映像（約 30–60 秒），之後即可秒開。
   - Apple Silicon 建議先從 **720p** 或 **1080p 原生**、**60 FPS** 開始測試。

---

## 遊戲內快捷鍵

- **`` ` ``（左上角反引號鍵）**、**Insert** 或手把 **R3 + L2**：開啟/關閉遊戲內設定疊加層選單
- **Q / E** 或 **L1 / R1**：切換遊戲內選單分頁
- **F12**：截圖並儲存至 `~/Library/Application Support/Sengoku Basara 4 Sumeragi/user/screenshots`
- **F11**（開啟渲染追蹤時）：擷取渲染幀追蹤與純淨截圖

---

## 從原始碼編譯（macOS Apple Silicon）

1. 透過 Homebrew 安裝編譯工具：
   ```bash
   brew install cmake ninja glslang pkgconf boost llvm spirv-tools spirv-llvm-translator
   ```
2. 首次編譯 x86-64 相依函式庫（Vulkan Loader、Mesa KosmicKrisp、SDL3、FFmpeg、Zydis，約需 10–20 分鐘）：
   ```bash
   bash packaging/macos/build-deps.sh
   ```
3. 編譯 macOS 原生核心與 GPU 函式庫：
   ```bash
   bash build.sh
   ```
4. 編譯並簽署原生 SwiftUI `.app`：
   ```bash
   bash macos-app/build-app.sh
   ```
   成品將產生於專案根目錄：`Sengoku Basara 4 Sumeragi.app`。

---

## 致謝與授權條款

- **上游專案**：[razzconnect/basara4-native-pc](https://github.com/razzconnect/basara4-native-pc)（Razz）
- **macOS 適配參考**：[Fleurat/SpartanPort-macOS](https://github.com/Fleurat/SpartanPort-macOS)
- **圖形核心**：shadPS4 與 Mesa KosmicKrisp
- **GoldHEN 作弊碼（`CUSA01159` 01.02）**：Q8Despair
- **開源授權**：**GNU General Public License v2.0 or later**（[LICENSE](LICENSE)），完整第三方聲明請參閱 [NOTICE.md](NOTICE.md)。
