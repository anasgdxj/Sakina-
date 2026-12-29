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
import re
from pathlib import Path
from urllib.parse import unquote, urlparse

config = Path(".dart_tool/package_config.json")
if not config.is_file():
    raise SystemExit(f"Missing Flutter package configuration: {config}")

data = json.loads(config.read_text(encoding="utf-8"))
packages = {
    item.get("name"): item
    for item in data.get("packages", [])
    if item.get("name") in {"flutter_qiblah", "flutter_compass_v2"}
}
missing = {"flutter_qiblah", "flutter_compass_v2"} - packages.keys()
if missing:
    raise SystemExit(f"Missing resolved compass packages: {sorted(missing)}")

def package_root(entry):
    parsed = urlparse(entry["rootUri"])
    if parsed.scheme == "file":
        return Path(unquote(parsed.path))
    return (config.parent / unquote(entry["rootUri"])).resolve()

qiblah_gradle = package_root(packages["flutter_qiblah"]) / "android" / "build.gradle"
if not qiblah_gradle.is_file():
    raise SystemExit(f"flutter_qiblah Android Gradle file was not found: {qiblah_gradle}")
qiblah_source = qiblah_gradle.read_text(encoding="utf-8")
qiblah_patched = qiblah_source.replace("jcenter()", "mavenCentral()")
if "jcenter()" in qiblah_patched:
    raise SystemExit(f"Unsupported jcenter() repository declaration remains in {qiblah_gradle}")
qiblah_patched = re.sub(
    r"(?m)^(\s*compileSdkVersion\s+)(?:\d+|flutter\.compileSdkVersion)(\s*(?://.*)?)$",
    r"\g<1>36\g<2>",
    qiblah_patched,
)
qiblah_patched = re.sub(
    r"(?m)^(\s*compileSdk\s+)(?:\d+|flutter\.compileSdkVersion)(\s*(?://.*)?)$",
    r"\g<1>36\g<2>",
    qiblah_patched,
)
if not re.search(r"(?m)^\s*compileSdk(?:Version)?\s+36\b", qiblah_patched):
    raise SystemExit(
        "Could not safely raise flutter_qiblah compile SDK to Android 36. "
        f"Review {qiblah_gradle}:\n{qiblah_source}"
    )
if qiblah_patched != qiblah_source:
    qiblah_gradle.write_text(qiblah_patched, encoding="utf-8")
print(f"Patched flutter_qiblah repository and compile SDK 36: {qiblah_gradle}")

compass_root = package_root(packages["flutter_compass_v2"]) / "android"
gradle_candidates = [compass_root / "build.gradle", compass_root / "build.gradle.kts"]
gradle_file = next((path for path in gradle_candidates if path.is_file()), None)
if gradle_file is None:
    raise SystemExit(f"flutter_compass_v2 Android Gradle file was not found under {compass_root}")

source = gradle_file.read_text(encoding="utf-8")
patched = re.sub(
    r"(?m)^(\s*compileSdkVersion\s+)(?:33|flutter\.compileSdkVersion)(\s*(?://.*)?)$",
    r"\g<1>36\g<2>",
    source,
)
patched = re.sub(
    r"(?m)^(\s*compileSdk\s+)(?:33|flutter\.compileSdkVersion)(\s*(?://.*)?)$",
    r"\g<1>36\g<2>",
    patched,
)
if re.search(r"(?m)^\s*compileSdk(?:Version)?\s+(?:33|flutter\.compileSdkVersion)\b", patched):
    raise SystemExit(f"flutter_compass_v2 still targets Android API 33: {gradle_file}")
if patched == source and not re.search(r"(?m)^\s*compileSdk(?:Version)?\s+36\b", source):
    raise SystemExit(
        "Could not safely raise flutter_compass_v2 compile SDK. "
        f"Review {gradle_file}:\n{source}"
    )
if patched != source:
    gradle_file.write_text(patched, encoding="utf-8")
    print(f"Raised flutter_compass_v2 compile SDK to Android 36: {gradle_file}")
else:
    print(f"flutter_compass_v2 already compiles against Android 36: {gradle_file}")
PY
  # AGP 9 enables built-in Kotlin and the new DSL by default. The Flutter
  # add-to-app module still contains legacy plugins, so keep compatibility
  # enabled in both the generated Flutter host and the native host project.
  python3 - <<'PY'
from pathlib import Path

for path in (Path(".android/gradle.properties"), Path("../../gradle.properties")):
    if not path.is_file():
        raise SystemExit(f"Required Gradle properties file is missing: {path}")
    lines = path.read_text(encoding="utf-8").splitlines()
    values = {
        line.split("=", 1)[0].strip(): line.split("=", 1)[1].strip()
        for line in lines if "=" in line and not line.lstrip().startswith("#")
    }
    for key, value in (("android.builtInKotlin", "false"), ("android.newDsl", "false")):
        if key in values and values[key].lower() != value:
            raise SystemExit(f"Conflicting {key}={values[key]} in {path}")
        if key not in values:
            lines.append(f"{key}={value}")
    path.write_text("\\n".join(lines) + "\\n", encoding="utf-8")
    print(f"Enabled legacy Android Gradle compatibility in {path}")
PY

  # pub get resolves package_config, but the generated Android registrant can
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
