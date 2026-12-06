Sengoku Basara 4 Sumeragi — macOS Port (Apple Silicon)
======================================================

Quick Install:
1. Drag "Sengoku Basara 4 Sumeragi.app" into your Applications folder.
2. Because this open-source app is signed ad-hoc (not Apple-notarized), clear
   macOS quarantine once in Terminal before opening:

     xattr -cr "/Applications/Sengoku Basara 4 Sumeragi.app"

3. Open the app, choose your UI language (English / 简体中文 / 繁體中文),
   click "Browse..." to select your legally dumped decrypted PS4 CUSA01159
   folder (containing eboot.bin, sce_module/, sce_sys/), and click PLAY.

Requirements:
- Apple Silicon Mac (M1 or newer; Intel Macs are not supported)
- macOS 26 (Tahoe) or newer (required by Mesa KosmicKrisp Vulkan-on-Metal)
- Rosetta 2 (softwareupdate --install-rosetta --agree-to-license)
- Your own decrypted PS4 dump of Sengoku Basara 4 Sumeragi (CUSA01159)

Data Location:
- Saves, settings, shader cache, logs, and prepared game images are stored in:
  ~/Library/Application Support/Sengoku Basara 4 Sumeragi/

In-Game Shortcuts:
- ` (grave/tilde), Insert, or Controller R3 + L2 : Open in-game overlay menu
- F12                                            : Save screenshot
- F11 (when Tracer is enabled)                   : Capture render trace

License & Credits:
- GNU GPL v2.0 or later (see LICENSE and NOTICE.md).
- Upstream: https://github.com/razzconnect/basara4-native-pc
