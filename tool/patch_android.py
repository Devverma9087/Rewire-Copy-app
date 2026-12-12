"""Applies Steadfast's changes to the Android project that `flutter create` generated."""
import re
import shutil
import sys
from pathlib import Path

root = Path(sys.argv[1])
overlay = root / "android_overlay"
android = root / "android"

# 1. Copy our native files over the generated ones.
for f in overlay.rglob("*"):
    if f.is_file():
        dest = android / f.relative_to(overlay)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(f, dest)
        print("copied", dest.relative_to(root))

# Remove a generated Kotlin MainActivity if there is one (we ship a Java one).
for kt in (android / "app/src/main").rglob("MainActivity.kt"):
    kt.unlink()
    print("removed", kt)

# 2. Patch app/build.gradle(.kts).
kts = android / "app/build.gradle.kts"
groovy = android / "app/build.gradle"
g = kts if kts.exists() else groovy
s = g.read_text()
is_kts = g.suffix == ".kts"

s, n = re.subn(r"minSdk(Version)?\s*=?\s*flutter\.minSdkVersion", "minSdk = 26" if is_kts else "minSdkVersion 26", s)
print("minSdk patched:", n)

if is_kts:
    signing = '''
    signingConfigs {
        create("release") {
            val ks = System.getenv("KEYSTORE_PATH")
            if (ks != null) {
                storeFile = file(ks)
                storePassword = System.getenv("KEYSTORE_PASS")
                keyAlias = System.getenv("KEY_ALIAS") ?: "steadfast"
                keyPassword = System.getenv("KEYSTORE_PASS")
            }
        }
    }
'''
    s, n = re.subn(r"\n(\s*)buildTypes\s*\{", signing + r"\n\1buildTypes {", s, count=1)
    print("signing block added:", n)
    s, n = re.subn(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
                   'signingConfig = if (System.getenv("KEYSTORE_PATH") != null) signingConfigs.getByName("release") else signingConfigs.getByName("debug")', s)
    print("release signing switched:", n)
    s += '\ndependencies {\n    implementation("androidx.appcompat:appcompat:1.7.0")\n}\n'
else:
    s += "\ndependencies {\n    implementation 'androidx.appcompat:appcompat:1.7.0'\n}\n"
g.write_text(s)
print("---- " + g.name + " ----")
print(s)
