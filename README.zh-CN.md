# 《战国 BASARA 4 皇》macOS（Apple Silicon）原生移植版

<div align="center">

![macOS](https://img.shields.io/badge/Platform-macOS%20Apple%20Silicon-000000?logo=apple)
![SwiftUI](https://img.shields.io/badge/Launcher-Native%20SwiftUI%20(.app)-F05138?logo=swift)
![Vulkan](https://img.shields.io/badge/Graphics-Vulkan%201.3%20(KosmicKrisp)-E10019?logo=vulkan)
![Languages](https://img.shields.io/badge/UI-EN%20%7C%20%E7%AE%80%E4%BD%93%E4%B8%AD%E6%96%87%20%7C%20%E7%B9%81%E9%AB%94%E4%B8%AD%E6%96%87-C9A24A)
![License](https://img.shields.io/badge/License-GPL%20v2.0%2B-blue.svg)

</div>

[English](README.md) | **简体中文** | [繁體中文](README.zh-TW.md)

《战国 BASARA 4 皇》（PlayStation 4，`CUSA01159`）的开源 macOS（Apple Silicon）原生移植版及独立原生 SwiftUI `.app` 启动器。

游戏原有的 PS4 x86-64 代码在 Apple Silicon Mac 上通过 Rosetta 2 直接运行，无需传统 CPU 模拟；PS4 系统库由原生 C/C++ 逐函数重实现，音频由软件 Ngs2 + LibAtrac9 经 SDL3/CoreAudio 输出，GPU 渲染指令通过 Mesa **KosmicKrisp**（Vulkan-on-Metal）实时转换为 Vulkan 1.3。

> **不包含任何受版权保护的游戏文件。** 你必须提供自己从 PlayStation 4 主机合法提取的已解密游戏目录（测试版本：`CUSA01159`）。
>
> 本项目基于 Razz 的开源项目 [razzconnect/basara4-native-pc](https://github.com/razzconnect/basara4-native-pc)，macOS 适配参考了 [Fleurat/SpartanPort-macOS](https://github.com/Fleurat/SpartanPort-macOS)。与 Capcom 或 Sony Interactive Entertainment 无任何关联。

---

## 核心特性

- **独立原生 SwiftUI `.app` 启动器**：原生 `arm64` 界面内置完整运行环境（`basara4-core`、`libspartanportgpu.dylib`、Mesa KosmicKrisp、SDL3、FFmpeg），可直接拖入「应用程序」双击启动，无需安装 Homebrew 或 `python-tk`。
- **英 / 简 / 繁三语即时切换**：支持在界面与菜单栏一键切换 **English**、**简体中文**、**繁體中文**，并自动同步游戏内叠加层语言（`SPARTAN_UI_LANGUAGE`）。
- **独立便携数据目录**：存档、配置、着色器缓存、日志和构建镜像存放在 `~/Library/Application Support/Sengoku Basara 4 Sumeragi`（同时提供可选的 **导入现有数据…** 工具方便老用户迁移，新用户直接跳过即可）。
- **高帧率与分辨率自定义**：支持 360p–4K 渲染分辨率（MT Framework 20px tile 对齐）、60 / 90 / 120 / 144 / 165 / 240 / 无上限帧率解锁补丁、AMD FSR 1、RCAS 锐化及最高 16x 各向异性过滤。
- **补丁 / 更新管理（`.pkg`）、作弊码、DLC 管理与输入设置**：内置零依赖 PS4 FPKG（`.pkg`）解包器与无损软链覆盖管理器（支持官方 v01.02 更新包与 Mod，完整支持补丁 `eboot.bin` 与 `dvdroot_ps4/` 资源更新且不修改原版游戏目录）、`CUSA01159` 01.02 版 GoldHEN 作弊选项（作者：**Q8Despair**）、已解包 DLC 扫描器（自动识别 DLC `.pkg`）、主流手柄即插即用（DualSense / DualShock 4 / Xbox / Switch Pro）、键鼠双人模式及实时键鼠按键重映射。
- **崩溃诊断与脱敏报告**：游戏异常退出时自动分析日志并生成已脱敏的诊断 `.zip` 报告包。

---

## 系统要求

| 项目 | 要求 |
|---|---|
| **芯片** | Apple Silicon（M1 或更新机型；不支持 Intel Mac） |
| **操作系统** | macOS 26 (Tahoe) 或更高版本（Mesa KosmicKrisp 驱动要求） |
| **转译环境** | Rosetta 2（`softwareupdate --install-rosetta --agree-to-license`） |
| **内存与存储** | 建议 16 GB 统一内存，约 30 GB 可用磁盘空间 |
| **游戏文件** | 合法提取的已解密 PS4《战国 BASARA 4 皇》（`CUSA01159`）目录（内含 `eboot.bin`、`sce_module/`、`sce_sys/`） |

---

## 快速开始（直接下载 `.app`）

1. 前往 [Releases](https://github.com/DateMasanaga/basara4-Sumeragi-Port-AppleSilicon/releases) 页面下载 **`Sengoku-Basara-4-Sumeragi-macOS-AppleSilicon-v1.0.3.dmg`**。
2. 双击打开 `.dmg`，将 **`Sengoku Basara 4 Sumeragi.app`** 拖入 **`Applications（应用程序）`**。
3. 由于开源构建采用本地 ad-hoc 签名（未经 Apple 公证），首次打开前请在终端执行一次去除隔离属性命令：
   ```bash
   xattr -cr "/Applications/Sengoku Basara 4 Sumeragi.app"
   ```
4. 双击启动 **Sengoku Basara 4 Sumeragi.app**，在左侧选择界面语言（**English / 简体中文 / 繁體中文**），点击 **浏览…** 选择已解密的 `CUSA01159` 游戏目录，然后点击 **开始游戏**。
   - 首次启动会自动在应用数据目录构建链接镜像（约 30–60 秒），之后可秒开。
   - Apple Silicon 建议先以 **720p** 或 **1080p 原生**、**60 帧** 开始测试。

---

## 游戏内快捷键

- **`` ` ``（左上角反引号键）**、**Insert** 或手柄 **R3 + L2**：打开/关闭游戏内设置叠加层菜单
- **Q / E** 或 **L1 / R1**：切换游戏内菜单标签页
- **F12**：截图并保存至 `~/Library/Application Support/Sengoku Basara 4 Sumeragi/user/screenshots`
- **F11**（开启渲染追踪时）：捕获渲染帧追踪与纯净截图

---

## 从源码编译（macOS Apple Silicon）

1. 通过 Homebrew 安装编译工具：
   ```bash
   brew install cmake ninja glslang pkgconf boost llvm spirv-tools spirv-llvm-translator
   ```
2. 首次编译 x86-64 依赖库（Vulkan Loader、Mesa KosmicKrisp、SDL3、FFmpeg、Zydis，约需 10–20 分钟）：
   ```bash
   bash packaging/macos/build-deps.sh
   ```
3. 编译 macOS 原生核心与 GPU 库：
   ```bash
   bash build.sh
   ```
4. 编译并签名原生 SwiftUI `.app`：
   ```bash
   bash macos-app/build-app.sh
   ```
   产物将生成于项目根目录：`Sengoku Basara 4 Sumeragi.app`。

---

## 致谢与许可证

- **上游项目**：[razzconnect/basara4-native-pc](https://github.com/razzconnect/basara4-native-pc)（Razz）
- **macOS 适配参考**：[Fleurat/SpartanPort-macOS](https://github.com/Fleurat/SpartanPort-macOS)
- **图形核心**：shadPS4 与 Mesa KosmicKrisp
- **GoldHEN 作弊码（`CUSA01159` 01.02）**：Q8Despair
- **开源许可**：**GNU General Public License v2.0 or later**（[LICENSE](LICENSE)），完整第三方声明见 [NOTICE.md](NOTICE.md)。
