# 《战国 BASARA 4 皇》PC / macOS 原生移植版（Basara 4 Native Port）

[English](README.md) | **简体中文**

《战国 BASARA 4 皇》（PlayStation 4，`CUSA01159`）的开源原生移植版与启动器，支持 **Windows 10/11** 及 **macOS（Apple Silicon）**。

游戏原有的 PS4 x86-64 代码无需传统模拟即可直接执行（在 Apple Silicon Mac 上通过 Rosetta 2 高效运行）。PlayStation 4 系统库通过原生 C/C++ 逐函数重新实现，GPU 渲染指令实时转换为 Vulkan 1.3（macOS 上通过 Mesa KosmicKrisp 在 Metal 上运行）。

> **不包含任何受版权保护的游戏文件。** 你必须提供自己从 PlayStation 4 主机合法提取的游戏 dump（测试版本：`CUSA01159`）。
>
> 本项目源自 Razz 创建的开源逆向与游戏保存项目 [razzconnect/basara4-native-pc](https://github.com/razzconnect/basara4-native-pc)，macOS（Apple Silicon）适配参考了上游 [SpartanPort-macOS](https://github.com/Fleurat/SpartanPort-macOS) 方案。本项目与 Capcom 或 Sony Interactive Entertainment 没有任何关联。

## 核心特性

- **原生 CPU 执行**：无 CPU 解释器或传统模拟器开销，直接运行游戏原版 x86-64 指令（Apple Silicon Mac 通过 Rosetta 2 执行）。
- **软件 Ngs2 音频引擎**：逆向实现的软件 Ngs2 音频图，支持多声道 ATRAC9 流、LibAtrac9 解码、语音合成、PCM 播放与子混音，通过 SDL3 输出音频（macOS 端已适配 CoreAudio 缓冲策略）。
- **Vulkan 1.3 图形转换**：将 PS4 AMD GCN 着色器字节码与绘制调用实时转换为 SPIR-V / Vulkan 1.3（macOS 上通过 Mesa KosmicKrisp 驱动在 Apple Metal 上运行）。
- **自定义图形启动器**：支持分辨率选择、显示模式、各向异性过滤、FSR 1 缩放、RCAS 锐化、金手指、DLC 管理与键鼠/手柄映射。
- **解锁帧率上限**：内置内存补丁（`basara4_patches.py`），自动定位并解除引擎内置 60 FPS 帧率上限，支持 90、120、144、165、240 及无上限帧率。
- **GoldHEN 金手指**：支持 `CUSA01159` 01.02 更新版本的常用金手指（作者：Q8Despair），支持多项同时开启且互不冲突。
- **AMD FSR 1 与 RCAS 锐化**：支持将 720p/900p/1080p 画面清晰缩放至 1440p 或 4K。
- **最高 16x 各向异性过滤**：显著改善战场地面与远景贴图清晰度。
- **自动镜像准备流程**：首次启动自动完成 `prepare.py`、`link_libc.py`、`link_modules.py`、`content_profile.py` 等重定位与链接流程，不修改原始游戏 dump。

## 系统要求

### macOS（Apple Silicon）

| 项目 | 要求 |
|---|---|
| **芯片** | Apple Silicon（M1 或更新机型；不支持 Intel Mac） |
| **操作系统** | macOS 26 (Tahoe) 或更高版本（Mesa KosmicKrisp 驱动要求） |
| **转译环境** | Rosetta 2（首次运行自动提示安装，或执行 `softwareupdate --install-rosetta --agree-to-license`） |
| **图形后端** | Mesa KosmicKrisp（Vulkan-on-Metal，自动打包于 `bin/vulkan/` 或由 `build-deps.sh` 编译） |
| **内存与存储** | 建议 16 GB 统一内存，约 20 GB 可用磁盘空间 |
| **游戏文件** | 合法提取的已解密 PS4《战国 BASARA 4 皇》（`CUSA01159`）目录（包含 `eboot.bin`、`sce_module/`、`sce_sys/`） |

### Windows

| 项目 | 最低配置 | 推荐配置 |
|---|---|---|
| **操作系统** | Windows 10 64 位（1903 及以上） | Windows 10/11 64 位 |
| **处理器** | 支持 AVX 的 64 位 CPU（Intel Sandy Bridge / AMD FX 及以上） | 6 核 12 线程现代 CPU |
| **显卡** | 支持 Vulkan 1.3（GTX 1060 / RX 580） | RTX 2060 / RX 6600 及以上 |
| **内存** | 8 GB RAM | 16 GB RAM |

## macOS 快速开始

1. **准备游戏 dump**：将已解密的 PS4 游戏目录（内含 `eboot.bin`、`sce_module/`、`sce_sys/`）放到项目下的 `game/` 文件夹，或在启动器中点击 **Browse…** 选择目录。
2. **启动游戏**：
   ```bash
   python3 launcher/basara4_launcher.py
   ```
3. **首次启动准备**：在启动器中选择游戏目录、分辨率（Apple Silicon 建议先从 **720p** 或 **1080p Native**、**60 FPS** 开始测试）后点击 **PLAY**。首次启动会自动在 `out/` 生成链接镜像（约 30–60 秒），之后可秒开。

### DLC 支持

启动器会自动检测安装目录旁边的 `DLC/` 文件夹（不存在时检测 `user/dlc/`），也可点击 **Manage DLC…** 手动选择父目录。每个 DLC 需解压在以 16 位 entitlement label 命名的子文件夹内，且包含 `sce_sys/param.sfo`（不直接读取原始 `.pkg` 文件）。

## 启动器主要设置

| 选项 | 可选值 | 说明 |
|---|---|---|
| **Display Mode** | Windowed / Borderless fullscreen / Exclusive fullscreen | 窗口模式、无边框全屏或独占全屏 |
| **Resolution** | 360p ~ 1080p Native / 1440p / 1800p / 4K | 渲染/窗口分辨率（低于 1080p 会自动打内部渲染分辨率补丁） |
| **Upscaling** | Off / FSR 1 | AMD FSR 1 画面缩放 |
| **Sharpening (RCAS)** | 开 / 关 | 自适应对比度锐化滤镜 |
| **Anisotropic** | Off / 2x / 4x / 8x / 16x | 各向异性贴图过滤 |
| **Frame limit** | 60（默认）/ 90 / 120 / 144 / 165 / 240 / Unlimited | 超过 60 时通过内存补丁解除内置帧率限制 |
| **VSync** | 开 / 关 | 垂直同步 |
| **Tracer** | 开 / 关 | 开启渲染追踪、F11 抓帧与音频调试日志（`user/audio_debug.log`） |
| **Cheats** | 金币、天货金币、强化点数、武器点数、铭/等级点数 | 针对 `CUSA01159` 01.02 更新的 GoldHEN 金手指 |

## 游戏内快捷键

- **Insert**、**`` ` ``**（macOS 键盘左上角波浪/反引号键）或手柄 **R3 + L2**：打开游戏内设置菜单（可实时调整 FSR、各向异性过滤等）。
- **F12**：截图并保存至 `user/`。
- **L1 / R1**（或 **Q / E**）：切换游戏内菜单标签页。
- **F11**（开启 Tracer 时）：记录渲染帧抓取与音频时间戳标记。

## 从源码编译

### macOS（Apple Silicon）

1. 安装 Homebrew 编译工具：
   ```bash
   brew install cmake ninja glslang pkgconf boost llvm spirv-tools spirv-llvm-translator python-tk
   ```
2. 首次编译 x86-64 依赖库（Vulkan Loader、Mesa KosmicKrisp、SDL3、FFmpeg、Zydis 等，约需 10–20 分钟）：
   ```bash
   bash packaging/macos/build-deps.sh
   ```
3. 编译 macOS 原生核心与 GPU 库：
   ```bash
   bash build.sh
   ```
   编译产物位于 `out/basara4-core`、`out/gpu/libspartanportgpu.dylib` 及 `out/kosmickrisp_mesa_icd.json`。

### Windows（MSYS2 CLANG64）

```bash
bash build.sh
python packaging/basara4/make_package.py --out dist/basara4-windows
```

## 故障排查与日志

- `user/last_run.log`：核心运行时日志（初始化、着色器编译、崩溃回溯）。
- `user/prepare.log`：首次镜像准备与重定位日志。
- `user/audio_debug.log`：开启 Tracer 后的 Ngs2 音频调试日志。
- 更多说明请参见 [docs/BUG-SCAN-GUIDE.md](docs/BUG-SCAN-GUIDE.md) 与 [docs/AUDIO-VERIFICATION.md](docs/AUDIO-VERIFICATION.md)。

## 致谢与许可证

本项目采用 **GNU General Public License v2.0 or later**（[LICENSE](LICENSE)）开源许可。完整上游声明与第三方组件版权请参见 [NOTICE.md](NOTICE.md)。
