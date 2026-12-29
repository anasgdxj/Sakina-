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

  # flutter_qiblah 3.2.0 still declares the removed Gradle 9 jcenter() API.
  # Patch the resolved package in PUB_CACHE after every pub get so both CI
  # and local add-to-app builds use Maven Central without changing app code.
  python3 - <<'PY'
import json
from pathlib import Path
from urllib.parse import unquote, urlparse

config = Path(".dart_tool/package_config.json")
if not config.is_file():
    raise SystemExit(f"Missing Flutter package configuration: {config}")

data = json.loads(config.read_text(encoding="utf-8"))
entry = next(
    (item for item in data.get("packages", []) if item.get("name") == "flutter_qiblah"),
    None,
)
if entry is None:
    raise SystemExit("flutter_qiblah is not present in the resolved package configuration.")

root_uri = entry["rootUri"]
parsed = urlparse(root_uri)
if parsed.scheme == "file":
    package_root = Path(unquote(parsed.path))
else:
    package_root = (config.parent / unquote(root_uri)).resolve()

gradle_file = package_root / "android" / "build.gradle"
if not gradle_file.is_file():
    raise SystemExit(f"flutter_qiblah Android Gradle file was not found: {gradle_file}")

source = gradle_file.read_text(encoding="utf-8")
patched = source.replace("jcenter()", "mavenCentral()")
if "jcenter()" in patched:
    raise SystemExit(f"Unsupported jcenter() repository declaration remains in {gradle_file}")
if patched != source:
    gradle_file.write_text(patched, encoding="utf-8")
    print(f"Patched flutter_qiblah Gradle repositories: {gradle_file}")
else:
    print(f"flutter_qiblah Gradle repositories already use supported APIs: {gradle_file}")
PY

  # pub get resolves package_config, but the generated Android registrant can
  # remain the empty template until Flutter injects platform plugin files.
  # Build the release AAR as the supported module-generation step; the host
  # still consumes the source Gradle subproject below, not this AAR artifact., but the generated Android registrant can
  # remain the empty template until Flutter injects platform plugin files.
  # Build the release AAR as the supported module-generation step; the host
  # still consumes the source Gradle subproject below, not this AAR artifact.
  flutter build aar --no-debug --no-profile --no-pub
)

# Fail the build unless the generated add-to-app module actually sees the
# Android SharedPreferences federated plugin and wires it into its registrant.
# A successful Dart dependency resolution alone does not prove that the
# Android host APK will contain the plugin implementation.
python3 - "$MODULE_DIR" <<'PY'
import json
import sys
from pathlib import Path

module = Path(sys.argv[1])
metadata_candidates = sorted(module.rglob(".flutter-plugins-dependencies"))
if not metadata_candidates:
    package_configs = sorted(module.rglob("package_config.json"))
    registrants = sorted(module.rglob("GeneratedPluginRegistrant.java"))
    print("Flutter module file inventory:")
    for candidate in sorted(module.rglob("*")):
        if candidate.is_file() and (
            candidate.name in {"include_flutter.groovy", "build.gradle", "build.gradle.kts"}
            or candidate.name == "GeneratedPluginRegistrant.java"
        ):
            print(f"--- {candidate} ---")
            print(candidate.read_text(encoding="utf-8", errors="replace")[:12000])
    for package_config in package_configs:
        data = json.loads(package_config.read_text(encoding="utf-8"))
        matching = [
            package for package in data.get("packages", [])
            if package.get("name") in {"shared_preferences", "shared_preferences_android"}
        ]
        print(f"Packages in {package_config}: {matching}")
    raise SystemExit(
        "Flutter plugin metadata was not generated anywhere in the module. "
        f"package_config files: {[str(path) for path in package_configs]}; "
        f"registrant files: {[str(path) for path in registrants]}"
    )
metadata_path = metadata_candidates[0]
print(f"Using Flutter plugin metadata: {metadata_path}")

metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
android_plugins = metadata.get("plugins", {}).get("android", [])
matches = [
    plugin for plugin in android_plugins
    if plugin.get("name") == "shared_preferences_android"
]
if not matches:
    names = sorted(str(plugin.get("name")) for plugin in android_plugins)
    raise SystemExit(
        "shared_preferences_android is absent from the module's Android plugins. "
        f"Registered Android plugins: {names}"
    )

plugin_android = Path(matches[0]["path"]) / "android"
if not plugin_android.is_dir() or not (plugin_android / "build.gradle").exists() and not (plugin_android / "build.gradle.kts").exists():
    raise SystemExit(f"SharedPreferences Android plugin project is incomplete: {plugin_android}")

registrant_candidates = sorted(module.rglob("GeneratedPluginRegistrant.java"))
if not registrant_candidates:
    raise SystemExit("Generated Android plugin registrant is missing from the Flutter module.")
registrant = registrant_candidates[0]
print(f"Using generated Android plugin registrant: {registrant}")

registrant_source = registrant.read_text(encoding="utf-8")
if "SharedPreferencesPlugin" not in registrant_source:
    raise SystemExit(
        "GeneratedPluginRegistrant does not register SharedPreferencesPlugin. "
        f"Registrant path: {registrant}"
    )

print(f"Android SharedPreferences plugin dependency: {plugin_android}")
print(f"Generated registrant includes SharedPreferencesPlugin: {registrant}")
PY

test -f "$MODULE_INCLUDE"
echo "Flutter add-to-app module prepared and Android SharedPreferences plugin verified at $MODULE_DIR"
