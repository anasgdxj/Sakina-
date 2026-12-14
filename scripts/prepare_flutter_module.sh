#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_DIR="$ROOT_DIR/flutter_app"
MODULE_DIR="$ROOT_DIR/flutter_module"

if [[ ! -f "$SOURCE_DIR/pubspec.yaml" || ! -f "$SOURCE_DIR/lib/main.dart" ]]; then
  echo "Flutter source project is incomplete: $SOURCE_DIR" >&2
  exit 1
fi

# Validate the source app independently before embedding its Dart code.
(
  cd "$SOURCE_DIR"
  flutter pub get
  flutter analyze --no-pub --no-fatal-infos
  flutter test --no-pub
)

# Generate the official Flutter add-to-app wrapper. The generated .android directory
# is intentionally not committed; it is recreated by this script for every build.
rm -rf -- "$MODULE_DIR"
flutter create \
  --no-pub \
  --template=module \
  --org com.aistudio.sakeenah \
  --project-name sakeenah_module \
  "$MODULE_DIR"

rm -rf -- "$MODULE_DIR/lib"
mkdir -p "$MODULE_DIR/lib"
cp -R "$SOURCE_DIR/lib/." "$MODULE_DIR/lib/"
cp "$SOURCE_DIR/pubspec.yaml" "$MODULE_DIR/pubspec.yaml"
cat >> "$MODULE_DIR/pubspec.yaml" <<'YAML'
  module:
    androidX: true
    androidPackage: com.aistudio.sakeenah.flutter
    iosBundleIdentifier: com.aistudio.sakeenahFlutter
YAML

(
  cd "$MODULE_DIR"
  flutter pub get
)

if [[ ! -f "$MODULE_DIR/.android/include_flutter.groovy" ]]; then
  echo "Flutter module wrapper was not generated." >&2
  exit 1
fi

echo "Flutter module prepared from the checked-in flutter_app Dart sources."
