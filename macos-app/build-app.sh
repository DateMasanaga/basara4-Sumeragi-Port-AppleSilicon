#!/usr/bin/env bash
# Builds a standalone, native macOS SwiftUI .app launcher for Sengoku Basara 4 Sumeragi.
# Output: <repo>/Sengoku Basara 4 Sumeragi.app
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
APP_NAME="Sengoku Basara 4 Sumeragi"
EXEC_NAME="SengokuBasara4Launcher"
VERSION="1.0.3"
APP_OUT="$REPO_ROOT/$APP_NAME.app"

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Error: build-app.sh must run on macOS." >&2
    exit 1
fi

for req in "$REPO_ROOT/bin/basara4-core" \
           "$REPO_ROOT/bin/gpu/libspartanportgpu.dylib" \
           "$REPO_ROOT/bin/vulkan/libvulkan_kosmickrisp.dylib" \
           "$REPO_ROOT/bin/vulkan/kosmickrisp_mesa_icd.json"; do
    if [[ ! -f "$req" ]]; then
        echo "Error: required runtime file missing: $req" >&2
        echo "Build runtime first with build.sh and bundle dependencies into bin/." >&2
        exit 1
    fi
done

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "==> Compiling native SwiftUI launcher ($EXEC_NAME, arm64)..."
SWIFT_SOURCES=(
    "$SCRIPT_DIR/Sources/Localization.swift"
    "$SCRIPT_DIR/Sources/Models.swift"
    "$SCRIPT_DIR/Sources/SfoParser.swift"
    "$SCRIPT_DIR/Sources/Theme.swift"
    "$SCRIPT_DIR/Sources/LauncherEngine.swift"
    "$SCRIPT_DIR/Sources/Sheets/CheatsSheet.swift"
    "$SCRIPT_DIR/Sources/Sheets/DlcSheet.swift"
    "$SCRIPT_DIR/Sources/Sheets/PatchesSheet.swift"
    "$SCRIPT_DIR/Sources/Sheets/KeymapSheet.swift"
    "$SCRIPT_DIR/Sources/Sheets/ImportDataSheet.swift"
    "$SCRIPT_DIR/Sources/Sheets/CrashReportSheet.swift"
    "$SCRIPT_DIR/Sources/Sheets/CreditsSheet.swift"
    "$SCRIPT_DIR/Sources/ContentView.swift"
    "$SCRIPT_DIR/Sources/Basara4LauncherApp.swift"
)

# Prefer MacOSX26.5.sdk or MacOSX14.4.sdk when building with CommandLineTools
# (MacOSX27.2.sdk turns @State into a SwiftUIMacros macro only bundled with full Xcode).
SDK_FLAGS=()
CLANG_SDK_FLAGS=()
for cand_sdk in \
    /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk \
    /Library/Developer/CommandLineTools/SDKs/MacOSX14.4.sdk; do
    if [[ -d "$cand_sdk" ]]; then
        SDK_FLAGS=(-sdk "$cand_sdk")
        CLANG_SDK_FLAGS=(-isysroot "$cand_sdk")
        break
    fi
done

swiftc \
    -O \
    "${SDK_FLAGS[@]}" \
    -target arm64-apple-macosx14.0 \
    -swift-version 5 \
    -file-prefix-map "$REPO_ROOT=." \
    -debug-prefix-map "$REPO_ROOT=." \
    -framework SwiftUI \
    -framework AppKit \
    -framework CryptoKit \
    -framework UniformTypeIdentifiers \
    -o "$WORK/$EXEC_NAME" \
    "${SWIFT_SOURCES[@]}"
strip -S "$WORK/$EXEC_NAME"

echo "==> Compiling PS4 .pkg / patch overlay tool (basara4-patch-tool, arm64)..."
clang++ \
    -std=c++17 \
    -O2 \
    -arch arm64 \
    -mmacosx-version-min=14.0 \
    "${CLANG_SDK_FLAGS[@]}" \
    -ffile-prefix-map="$REPO_ROOT=." \
    "$REPO_ROOT/tools/ps4_patch_tool.cpp" \
    "$REPO_ROOT/tools/ps4_pkg_patch.cpp" \
    -o "$WORK/basara4-patch-tool"
strip -S "$WORK/basara4-patch-tool"

echo "==> Generating macOS .icns app icon from macos-app/Resources/AppIconSource.png..."
cp "$SCRIPT_DIR/Resources/AppIconSource.png" "$WORK/base_icon.png"

# Render a crisp 1024x1024 macOS squircle-masked icon with subtle shadow using CoreGraphics via Swift
cat > "$WORK/make_squircle.swift" <<'SWIFT'
import AppKit
import Foundation

let args = CommandLine.arguments
let inputPath = args[1]
let outputPath = args[2]

guard let src = NSImage(contentsOfFile: inputPath) else {
    fputs("Failed to load icon image\n", stderr)
    exit(1)
}

let canvasSize: CGFloat = 1024
let inset: CGFloat = 100
let rect = NSRect(x: inset, y: inset, width: canvasSize - inset * 2, height: canvasSize - inset * 2)
let radius: CGFloat = rect.width * 0.2237

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(canvasSize),
    pixelsHigh: Int(canvasSize),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else { exit(1) }

NSGraphicsContext.saveGraphicsState()
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = ctx
ctx.imageInterpolation = .high

// Soft macOS dock shadow
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
shadow.shadowBlurRadius = 32
shadow.shadowOffset = NSSize(width: 0, height: -14)
shadow.set()

let squircle = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
NSColor.black.setFill()
squircle.fill()

// Clear shadow and clip to squircle for artwork
NSGraphicsContext.saveGraphicsState()
NSShadow().set()
squircle.addClip()
src.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)

// Subtle warm gold inner rim
NSColor(calibratedRed: 0.85, green: 0.69, blue: 0.34, alpha: 0.45).setStroke()
let rim = NSBezierPath(roundedRect: rect.insetBy(dx: 3, dy: 3), xRadius: radius - 3, yRadius: radius - 3)
rim.lineWidth = 6
rim.stroke()
NSGraphicsContext.restoreGraphicsState()

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
try png.write(to: URL(fileURLWithPath: outputPath))
SWIFT

swift "$WORK/make_squircle.swift" "$WORK/base_icon.png" "$WORK/icon_1024.png"

ICONSET="$WORK/AppIcon.iconset"
mkdir -p "$ICONSET"
for sz in 16 32 128 256 512; do
    sips -z "$sz" "$sz" "$WORK/icon_1024.png" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null
    sz2=$((sz * 2))
    sips -z "$sz2" "$sz2" "$WORK/icon_1024.png" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$WORK/AppIcon.icns"

echo "==> Assembling $APP_NAME.app bundle..."
STAGE_APP="$WORK/$APP_NAME.app"
CONTENTS="$STAGE_APP/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RES_DIR="$CONTENTS/Resources"

mkdir -p "$MACOS_DIR" "$RES_DIR/scripts" "$RES_DIR/launcher_py"

cp "$WORK/$EXEC_NAME" "$MACOS_DIR/$EXEC_NAME"
chmod +x "$MACOS_DIR/$EXEC_NAME"

sed "s/__VERSION__/$VERSION/g" "$SCRIPT_DIR/Info.plist.template" > "$CONTENTS/Info.plist"
cp "$WORK/AppIcon.icns" "$RES_DIR/AppIcon.icns"
cp "$WORK/base_icon.png" "$RES_DIR/basara4_cover_fallback.png"

# Copy self-contained x86-64 runtime & KosmicKrisp Vulkan stack (preserving symlinks)
ditto "$REPO_ROOT/bin" "$RES_DIR/bin"
cp "$WORK/basara4-patch-tool" "$RES_DIR/bin/basara4-patch-tool"
chmod +x "$RES_DIR/bin/basara4-patch-tool"
find "$RES_DIR/bin" -name '.DS_Store' -delete
# Strip debug symbols from bundled runtime binaries for smaller, cleaner public releases
for strip_target in \
    "$RES_DIR/bin/basara4-core" \
    "$RES_DIR/bin/spartanport-gpu-capabilities" \
    "$RES_DIR/bin/gpu/libspartanportgpu.dylib"; do
    [[ -f "$strip_target" ]] && strip -S "$strip_target"
done

echo "==> Scrubbing local build-machine paths from bundled __TEXT,__cstring sections..."
/usr/bin/python3 - "$RES_DIR/bin" <<'PY'
import pathlib, re, subprocess, sys

root = pathlib.Path(sys.argv[1])
# Match any /Users/<name>/... build-machine prefix (including nested caches/workspaces)
pat = re.compile(
    rb"/Users/[A-Za-z0-9._-]+(?:/\.gemini/(?:tasks/[A-Za-z0-9._-]+/workspace|users/[A-Za-z0-9._-]+/Library/Caches)|/Library/Caches)?"
)

def cstring_ranges(path):
    out = subprocess.check_output(["otool", "-l", str(path)], text=True)
    ranges, cur = [], {}
    for line in out.splitlines():
        s = line.strip()
        if s == "Section":
            if cur.get("segname") == "__TEXT" and cur.get("sectname") == "__cstring":
                off, sz = int(cur["offset"], 0), int(cur["size"], 0)
                if off > 0 and sz > 0:
                    ranges.append((off, off + sz))
            cur = {}
        elif s.startswith(("sectname ", "segname ", "offset ", "size ")):
            k, v = s.split(None, 1)
            cur[k] = v
    if cur.get("segname") == "__TEXT" and cur.get("sectname") == "__cstring":
        off, sz = int(cur["offset"], 0), int(cur["size"], 0)
        if off > 0 and sz > 0:
            ranges.append((off, off + sz))
    return ranges

def neutral_path(length):
    base = b"/opt/basara4-build/release/pkg/runtime/deps/local/workspace/src"
    if length <= len(base):
        rep = base[:length]
    else:
        rep = base + b"/" + b"b" * (length - len(base) - 1)
    if rep.endswith(b"/"):
        rep = rep[:-1] + b"x"
    assert len(rep) == length
    return rep

for path in sorted(root.rglob("*")):
    if not path.is_file() or path.is_symlink():
        continue
    if path.suffix != ".dylib" and not (path.stat().st_mode & 0o111):
        continue
    ranges = cstring_ranges(path)
    if not ranges:
        continue
    buf = bytearray(path.read_bytes())
    changed = 0
    for start, end in ranges:
        chunk = bytes(buf[start:end])
        for m in pat.finditer(chunk):
            rep = neutral_path(m.end() - m.start())
            buf[start + m.start():start + m.end()] = rep
            changed += 1
    if changed:
        path.write_bytes(bytes(buf))
        print(f"  scrubbed {changed} path string(s) in {path.relative_to(root)}")
PY

# Copy preparation scripts & patch/cheat Python modules
for py in prepare.py link_libc.py link_modules.py content_profile.py isa_rewrite.py; do
    cp "$REPO_ROOT/scripts/$py" "$RES_DIR/scripts/$py"
done
for py in basara4_patches.py basara4_cheats.py basara4_dlc.py patch_runner.py; do
    cp "$SCRIPT_DIR/Resources/$py" "$RES_DIR/launcher_py/$py"
done
chmod +x "$RES_DIR/launcher_py/patch_runner.py"

# Licenses & notices
cp "$REPO_ROOT/NOTICE.md" "$RES_DIR/NOTICE.md"
cp "$REPO_ROOT/LICENSE" "$RES_DIR/LICENSE"

# Safety check: ensure no copyrighted game files or user saves are bundled
FORBIDDEN=$(find "$STAGE_APP" \( -iname 'eboot.bin' -o -iname 'sce_module' -o -iname 'sce_sys' \
    -o -iname 'savedata' -o -iname '*.pkg' -o -iname '*.sprx' -o -iname '*.prx' \) -print)
if [[ -n "$FORBIDDEN" ]]; then
    echo "Error: forbidden game/user files detected in app bundle:" >&2
    echo "$FORBIDDEN" >&2
    exit 1
fi

echo "==> Ad-hoc code signing bundle (inside out)..."
find "$RES_DIR/bin" -type f \( -perm -u+x -o -name '*.dylib' \) -print0 | xargs -0 codesign --force --sign -
codesign --force --sign - "$MACOS_DIR/$EXEC_NAME"
codesign --force --sign - "$STAGE_APP"
codesign --verify --deep --strict "$STAGE_APP"

echo "==> Installing to $APP_OUT..."
rm -rf "$APP_OUT"
ditto "$STAGE_APP" "$APP_OUT"
touch "$APP_OUT"

echo "==> Done!"
du -sh "$APP_OUT"
