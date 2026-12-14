#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODULE_DIR="$ROOT_DIR/flutter_app"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

# Preserve the authored Dart application while replacing the incomplete app-style
# Android scaffold with Flutter's generated add-to-app module scaffolding.
for item in lib test pubspec.yaml; do
  if [[ ! -e "$MODULE_DIR/$item" ]]; then
    echo "::error::Required Flutter source is missing: $item"
    exit 1
  fi
  cp -a "$MODULE_DIR/$item" "$TEMP_DIR/$item"
done

find "$MODULE_DIR" -mindepth 1 -maxdepth 1 -exec rm -rf {} +

flutter create \
  --template=module \
  --org com.aistudio \
  --project-name sakeenah_flutter \
  --platforms=android \
  --overwrite \
  "$MODULE_DIR"

rm -rf "$MODULE_DIR/lib" "$MODULE_DIR/test"
cp -a "$TEMP_DIR/lib" "$MODULE_DIR/lib"
cp -a "$TEMP_DIR/test" "$MODULE_DIR/test"
cp "$TEMP_DIR/pubspec.yaml" "$MODULE_DIR/pubspec.yaml"

cd "$MODULE_DIR"
flutter pub get
