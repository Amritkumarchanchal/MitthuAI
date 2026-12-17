#!/bin/bash
set -e

APP_NAME="MitthuAI"
BUILD_DIR="build"
APP_DIR="${BUILD_DIR}/${APP_NAME}.app"
DMG_PATH="${BUILD_DIR}/${APP_NAME}.dmg"

# ./build.sh                    → build/MitthuAI.app for this Mac
# ./build.sh --universal        → arm64 + x86_64 in one bundle (what we ship)
# ./build.sh --dmg              → also package build/MitthuAI.dmg (needs dmgbuild)
# ./build.sh --version 1.2.0    → stamp that version into the bundle
# ./build.sh --no-install       → leave it in build/ (a local build is otherwise
#                                  installed into /Applications and relaunched)
MAKE_DMG=0
INSTALL=1
# CI and release builds never touch /Applications.
if [ -n "${CI:-}" ] || [ -n "${GITHUB_ACTIONS:-}" ]; then INSTALL=0; fi
UNIVERSAL=0
VERSION="${MITTHUAI_VERSION:-}"
while [ $# -gt 0 ]; do
    case "$1" in
        --dmg) MAKE_DMG=1 ;;
        --universal) UNIVERSAL=1 ;;
        --version) VERSION="$2"; shift ;;
        --version=*) VERSION="${1#*=}" ;;
        --no-install) INSTALL=0 ;;
        --install) INSTALL=1 ;;
        -h|--help)
            echo "usage: ./build.sh [--universal] [--dmg] [--version X.Y.Z] [--no-install]"
            exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

# Releases are built for both architectures; a local build targets this Mac only
# so it stays fast.
if [ "$UNIVERSAL" = "1" ]; then
    ARCHS=(arm64 x86_64)
else
    ARCHS=("$(uname -m)")
fi
HOST_TARGET="$(uname -m)-apple-macosx12.0"

echo "============================================="
echo "Building ${APP_NAME} for macOS (${ARCHS[*]})"
echo "============================================="

echo "Cleaning old build..."
rm -rf "$BUILD_DIR"
mkdir -p "${APP_DIR}/Contents/"{MacOS,Resources}

# Newer SDKs implement SwiftUI property wrappers (@State etc.) as compiler
# macros; bare swiftc needs to be told where the macro plugins live.
SDK_PATH="$(xcrun --show-sdk-path)"
TOOLCHAIN_USR="$(dirname "$(dirname "$(xcrun --find swiftc)")")"
PLUGIN_FLAGS=""
for p in "${SDK_PATH}/usr/lib/swift/host/plugins" \
         "${TOOLCHAIN_USR}/lib/swift/host/plugins"; do
    if [ -d "$p" ]; then
        PLUGIN_FLAGS="${PLUGIN_FLAGS} -plugin-path ${p}"
    fi
done

# Every file in Sources/MitthuAI is compiled — adding a source file needs no
# change here.
SOURCES=(Sources/MitthuAI/*.swift)
echo "Compiling ${#SOURCES[@]} Swift sources..."

SLICES=()
for arch in "${ARCHS[@]}"; do
    echo "  → ${arch}"
    swiftc \
        -O \
        -sdk "$SDK_PATH" \
        -target "${arch}-apple-macosx12.0" \
        ${PLUGIN_FLAGS} \
        "${SOURCES[@]}" \
        -o "${BUILD_DIR}/${APP_NAME}-${arch}"
    SLICES+=("${BUILD_DIR}/${APP_NAME}-${arch}")
done

BINARY="${APP_DIR}/Contents/MacOS/${APP_NAME}"
if [ "${#SLICES[@]}" -gt 1 ]; then
    echo "Merging architectures..."
    lipo -create "${SLICES[@]}" -output "$BINARY"
else
    mv "${SLICES[0]}" "$BINARY"
fi
rm -f "${SLICES[@]}"
lipo -info "$BINARY" | sed 's/^/  /'

echo "Configuring app bundle..."
cp Info.plist "${APP_DIR}/Contents/Info.plist"

# A release stamps its tag into the bundle so About/Finder and crash reports
# agree with the version on the website.
if [ -n "$VERSION" ]; then
    SHORT_VERSION="${VERSION#v}"
    BUILD_NUMBER="${GITHUB_RUN_NUMBER:-1}"
    /usr/libexec/PlistBuddy \
        -c "Set :CFBundleShortVersionString ${SHORT_VERSION}" \
        -c "Set :CFBundleVersion ${BUILD_NUMBER}" \
        "${APP_DIR}/Contents/Info.plist"
    echo "  version ${SHORT_VERSION} (build ${BUILD_NUMBER})"
fi

# Generate the parrot app icon from Tools/MakeIcon.swift (AppKit vectors →
# .iconset → .icns). Falls back to a stock icon if anything here fails so a
# toolchain hiccup can never break the build.
echo "Generating app icon..."
ICONSET="${BUILD_DIR}/AppIcon.iconset"
if swiftc -O -sdk "$SDK_PATH" -target "$HOST_TARGET" Tools/MakeIcon.swift \
       -o "${BUILD_DIR}/makeicon" 2>/dev/null \
   && "${BUILD_DIR}/makeicon" "$ICONSET" 2>/dev/null \
   && iconutil -c icns "$ICONSET" -o "${APP_DIR}/Contents/Resources/AppIcon.icns" 2>/dev/null; then
    echo "  ✓ parrot icon generated"
    rm -rf "$ICONSET" "${BUILD_DIR}/makeicon"
else
    echo "  ! icon generation failed — using a stock icon"
    cp /System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/UserIcon.icns \
       "${APP_DIR}/Contents/Resources/AppIcon.icns" 2>/dev/null || true
fi

# Signing decides whether macOS remembers your permissions.
#
# An ad-hoc signature identifies the app by a hash of its exact bytes, so every
# rebuild looks like a brand-new app to macOS and Accessibility has to be
# allowed again. Signed with the same certificate every time, the app keeps its
# identity — and its permissions — across rebuilds. Tools/make-signing-cert.sh
# makes that certificate once, on this Mac only. Without it we fall back to
# ad-hoc (what releases use; see docs/RELEASING.md for Developer ID).
SIGN_ID="${MITTHUAI_SIGN_IDENTITY:-MitthuAI Local Signing}"
if [ -z "${CI:-}" ] && security find-identity -p codesigning 2>/dev/null | grep -q "\"${SIGN_ID}\""; then
    echo "Signing with \"${SIGN_ID}\" (permissions survive rebuilds)..."
    codesign --force --deep -s "$SIGN_ID" --entitlements entitlements.plist "${APP_DIR}"
else
    echo "Signing (ad-hoc)..."
    codesign --force --deep -s - --entitlements entitlements.plist "${APP_DIR}" || true
    if [ -z "${CI:-}" ]; then
        echo "  ! ad-hoc: macOS will ask for Accessibility again after this build."
        echo "    Run ./Tools/make-signing-cert.sh once so it remembers across rebuilds."
    fi
fi

if [ "$MAKE_DMG" = "1" ]; then
    echo "Packaging disk image..."
    if ! command -v dmgbuild >/dev/null 2>&1; then
        echo "  ! dmgbuild not found — install it with: pip3 install dmgbuild" >&2
        exit 1
    fi
    rm -f "$DMG_PATH"
    dmgbuild -s dmgbuild-settings.py \
             -D app="$APP_DIR" "$APP_NAME" "$DMG_PATH"
    echo "  ✓ ${DMG_PATH}"
fi

if [ "$INSTALL" = "1" ]; then
    DEST="/Applications/${APP_NAME}.app"
    BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "${APP_DIR}/Contents/Info.plist")"
    echo "Installing into /Applications..."
    # Quit whichever copy is running (this build's or an older install) so the
    # new one takes over cleanly. Your data lives in Application Support and
    # is never touched.
    osascript -e "tell application id \"${BUNDLE_ID}\" to quit" >/dev/null 2>&1 || true
    for _ in $(seq 1 10); do
        pgrep -f "${APP_NAME}.app/Contents/MacOS/${APP_NAME}" >/dev/null || break
        sleep 1
    done
    pkill -f "${APP_NAME}.app/Contents/MacOS/${APP_NAME}" 2>/dev/null || true
    rm -rf "$DEST"
    ditto "$APP_DIR" "$DEST"
    xattr -cr "$DEST" 2>/dev/null || true
    # One MitthuAI, not two: once it's in /Applications, the copy in build/
    # is forgotten by Launchpad/Spotlight and removed, so only one shows.
    LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
    [ -x "$LSREGISTER" ] && "$LSREGISTER" -u "$APP_DIR" >/dev/null 2>&1 || true
    rm -rf "$APP_DIR"
    [ -x "$LSREGISTER" ] && "$LSREGISTER" -f "$DEST" >/dev/null 2>&1 || true
    open "$DEST"
    echo "  ✓ installed and started: ${DEST}"
fi

echo "============================================="
if [ "$INSTALL" = "1" ]; then echo "Done: /Applications/${APP_NAME}.app"; else echo "Done: ${APP_DIR}"; fi
if [ "$INSTALL" = "1" ]; then
    echo "Running from /Applications/${APP_NAME}.app"
else
    echo "Run:  open ${APP_DIR}"
fi
echo "============================================="
