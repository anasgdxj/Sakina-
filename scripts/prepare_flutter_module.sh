#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODULE_DIR="$ROOT_DIR/.generated/flutter_module"
MODULE_INCLUDE="$MODULE_DIR/.android/include_flutter.groovy"

if [[ ! -f "$MODULE_INCLUDE" ]]; then
  rm -rf "$MODULE_DIR"
  mkdir -p "$(dirname "$MODULE_DIR")"
  flutter create \
    --template=module \
    --org=com.aistudio.sakeenah \
    --project-name=sakeenah_module \
    "$MODULE_DIR"
fi

# The source of truth remains flutter_app/. Copy its Dart code into the
# generated add-to-app module; Flutter owns and regenerates the .android tree.
rm -rf "$MODULE_DIR/lib" "$MODULE_DIR/assets"
mkdir -p "$MODULE_DIR/lib"
cp -a "$ROOT_DIR/flutter_app/lib/." "$MODULE_DIR/lib/"
if [[ -d "$ROOT_DIR/flutter_app/assets" ]]; then
  mkdir -p "$MODULE_DIR/assets"
  cp -a "$ROOT_DIR/flutter_app/assets/." "$MODULE_DIR/assets/"
fi
test -s "$MODULE_DIR/assets/quran/quran-uthmani.txt"
test -s "$MODULE_DIR/assets/quran/quran-metadata.xml"
test -s "$MODULE_DIR/assets/quran/TANZIL_NOTICE.txt"
test -s "$MODULE_DIR/assets/catalog/dhikr_presets.json"
cp "$ROOT_DIR/flutter_app/pubspec.yaml" "$MODULE_DIR/pubspec.yaml"

cat >> "$MODULE_DIR/pubspec.yaml" <<'YAML'

module:
  androidX: true
  androidPackage: com.aistudio.sakeenah
  iosBundleIdentifier: com.aistudio.sakeenah
YAML

(
  cd "$MODULE_DIR"
  flutter pub get
)

test -f "$MODULE_INCLUDE"
echo "Flutter add-to-app module prepared at $MODULE_DIR"
