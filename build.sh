#!/usr/bin/env bash
#
# Builds the iOS xcframeworks for the GodotGoogleSignInIOS GDExtension into
# addons/GodotGoogleSignInIOS/bin/.
#
# Requirements: macOS with an Xcode whose toolchain is Swift 6.3+ (Xcode 26.1
# or newer) — the pinned SwiftGodot revision declares swift-tools-version 6.3.
#
# Usage:  ./build.sh            # Release (default)
#         CONFIG=Debug ./build.sh
#
set -euo pipefail
cd "$(dirname "$0")"

CONFIG="${CONFIG:-Release}"
SCHEME="GodotGoogleSignInIOS"
DERIVED="build/DerivedData"
BIN="addons/GodotGoogleSignInIOS/bin"

build() { # $1 = xcodebuild destination, $2 = derived-data subdir
	xcodebuild build \
		-scheme "$SCHEME" \
		-destination "$1" \
		-derivedDataPath "$DERIVED/$2" \
		-configuration "$CONFIG" \
		-skipPackagePluginValidation \
		-skipMacroValidation \
		CODE_SIGNING_ALLOWED=NO \
		OTHER_LDFLAGS="-Wl,-headerpad_max_install_names"
}

echo "== Building iOS device slice =="
build "generic/platform=iOS" ios
echo "== Building iOS simulator slice =="
build "generic/platform=iOS Simulator" sim

DEV="$DERIVED/ios/Build/Products/$CONFIG-iphoneos"
SIM="$DERIVED/sim/Build/Products/$CONFIG-iphonesimulator"

# SwiftPM's "PackageFrameworks" frameworks are bare (binary only);
# xcodebuild -create-xcframework refuses frameworks without an Info.plist.
write_plist_if_missing() { # $1 = framework dir, $2 = executable/framework name
	if [ -f "$1/Info.plist" ]; then
		return
	fi
	cat > "$1/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleExecutable</key>
	<string>$2</string>
	<key>CFBundleIdentifier</key>
	<string>com.yofiasi.godot.$(echo "$2" | tr '[:upper:]' '[:lower:]')</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>$2</string>
	<key>CFBundlePackageType</key>
	<string>FMWK</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>MinimumOSVersion</key>
	<string>17.0</string>
</dict>
</plist>
EOF
}

# GoogleSignIn ships localized strings + its privacy manifest in a SwiftPM
# resource bundle. The SDK code is statically linked into our framework, so its
# bundle lookup resolves relative to our framework — copy the bundle inside it.
for products in "$DEV" "$SIM"; do
	for bundle in "$products"/GoogleSignIn_*.bundle "$products"/*_GoogleSignIn.bundle; do
		if [ -d "$bundle" ]; then
			echo "Embedding resource bundle $(basename "$bundle") into $SCHEME.framework"
			cp -R "$bundle" "$products/PackageFrameworks/$SCHEME.framework/"
		fi
	done
done

mkdir -p "$BIN"
for fw in "$SCHEME" SwiftGodot; do
	for dir in "$DEV" "$SIM"; do
		framework="$dir/PackageFrameworks/$fw.framework"
		if [ ! -d "$framework" ]; then
			echo "ERROR: expected $framework — did the SwiftPM product/dependency stop being dynamic?" >&2
			exit 1
		fi
		write_plist_if_missing "$framework" "$fw"
	done
	rm -rf "$BIN/$fw.xcframework"
	xcodebuild -create-xcframework \
		-framework "$DEV/PackageFrameworks/$fw.framework" \
		-framework "$SIM/PackageFrameworks/$fw.framework" \
		-output "$BIN/$fw.xcframework"
done

echo "== Done =="
ls -la "$BIN"
