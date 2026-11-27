Sengoku Basara 4 Sumeragi — macOS Port (Apple Silicon)

Requirements:
- A Mac with Apple Silicon (M1 or newer)
- macOS 26 (Tahoe) or newer (required by Mesa's KosmicKrisp Vulkan-on-Metal driver)
- Rosetta 2 (installed automatically on first run, or via: softwareupdate --install-rosetta --agree-to-license)
- Your own decrypted PS4 dump of Sengoku Basara 4 Sumeragi (CUSA01159: folder containing eboot.bin, sce_module/, sce_sys/)

Building from source:
1. Build the x86-64 dependencies (Vulkan Loader, KosmicKrisp, SDL3, FFmpeg, etc.) once:
   bash packaging/macos/build-deps.sh
2. Compile the macOS x86-64 native runtime and GPU library:
   bash build.sh
3. Launch the GUI launcher (requires Homebrew python-tk):
   brew install python-tk
   python3 launcher/basara4_launcher.py

Notes:
- The original PS4 x86-64 game code executes under Rosetta 2 with ROSETTA_ADVERTISE_AVX=1.
- Graphics run through shadPS4's Vulkan video core backed by Mesa's KosmicKrisp (Vulkan on Metal).
- Start at 720p with 60 FPS limit; raise resolution depending on your Apple Silicon GPU core count.
- Press Insert or ` (grave/tilde key) or R3 + L2 on a controller to open the in-game overlay menu.
