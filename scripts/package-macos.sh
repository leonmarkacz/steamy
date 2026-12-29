#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

if [ "$(uname -m)" != "arm64" ]; then
    echo "Steamy v0.1 only packages Apple Silicon builds" >&2
    exit 1
fi

VERSION=$(awk -F '"' '/^version = / { print $2; exit }' Cargo.toml)
APP="$ROOT/dist/Steamy.app"
ZIP="$ROOT/dist/Steamy-$VERSION-macos-arm64.zip"
SIGN_IDENTITY="${CODESIGN_IDENTITY:--}"
NOTARY_PROFILE="${NOTARY_PROFILE:-}"

if [ -n "$NOTARY_PROFILE" ] && [ "$SIGN_IDENTITY" = "-" ]; then
    echo "NOTARY_PROFILE requires CODESIGN_IDENTITY to be a Developer ID Application identity" >&2
    exit 1
fi

cargo fmt -- --check
cargo clippy --locked -- -D warnings
cargo test --locked
CARGO_HOME_DIR="${CARGO_HOME:-$HOME/.cargo}"
RUSTUP_HOME_DIR="${RUSTUP_HOME:-$HOME/.rustup}"
RUSTC_SYSROOT=$(rustc --print sysroot)
SEP=$(printf '\037')
RELEASE_RUSTFLAGS=""
if [ -n "${CARGO_ENCODED_RUSTFLAGS:-}" ]; then
    RELEASE_RUSTFLAGS="$CARGO_ENCODED_RUSTFLAGS"
elif [ -n "${RUSTFLAGS:-}" ]; then
    for flag in $RUSTFLAGS; do
        RELEASE_RUSTFLAGS="${RELEASE_RUSTFLAGS:+${RELEASE_RUSTFLAGS}${SEP}}${flag}"
    done
fi
for mapping in \
    "$HOME=/home" \
    "$RUSTUP_HOME_DIR=/rustup" \
    "$RUSTC_SYSROOT=/rustc" \
    "$RUSTC_SYSROOT/lib/rustlib/src/rust=/rustc" \
    "$CARGO_HOME_DIR=/cargo" \
    "$ROOT=."
do
    RELEASE_RUSTFLAGS="${RELEASE_RUSTFLAGS:+${RELEASE_RUSTFLAGS}${SEP}}--remap-path-prefix=${mapping}"
done

CARGO_ENCODED_RUSTFLAGS="$RELEASE_RUSTFLAGS" cargo build --release --locked

rm -rf "$APP" "$ZIP"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"
install -m 755 target/release/steamy "$APP/Contents/MacOS/steamy"
install -m 644 resources/icons/Steamy.icns "$APP/Contents/Resources/Steamy.icns"
sed "s/@VERSION@/$VERSION/g" resources/Info.plist > "$APP/Contents/Info.plist"

plutil -lint "$APP/Contents/Info.plist"
file "$APP/Contents/MacOS/steamy" | grep -q 'arm64'

if [ "$SIGN_IDENTITY" = "-" ]; then
    echo "warning: signing ad-hoc (set CODESIGN_IDENTITY for Developer ID signing)" >&2
    codesign --force --options runtime --sign - "$APP"
else
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi
codesign --verify --deep --strict "$APP"

ditto -c -k --norsrc --noextattr --keepParent "$APP" "$ZIP"

if [ -n "$NOTARY_PROFILE" ]; then
    xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$APP"
    xcrun stapler validate "$APP"
    rm -f "$ZIP"
    ditto -c -k --norsrc --noextattr --keepParent "$APP" "$ZIP"
fi

unzip -tq "$ZIP"
echo "$ZIP"
