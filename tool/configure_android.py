#!/usr/bin/env python3
"""Run once after `flutter create --platforms=android .` to apply Shadow Delivery release config:
applicationId, minSdk, key.properties signing, AdMob app-id placeholder, INTERNET permission,
landscape orientation, R8 shrinking. Safe to run repeatedly."""
import pathlib, re, sys

APP_ID = "com.shadowdelivery.game"
TEST_ADMOB_APP_ID = "ca-app-pub-3940256099942544~3347511713"  # Google sample app id
root = pathlib.Path(__file__).resolve().parent.parent / "android"
gradle = root / "app" / ("build.gradle.kts" if (root / "app" / "build.gradle.kts").exists() else "build.gradle")
manifest = root / "app" / "src" / "main" / "AndroidManifest.xml"
if not gradle.exists() or not manifest.exists():
    sys.exit("android/ not found - run: flutter create --platforms=android --org com.shadowdelivery --project-name shadow_delivery .")

g = gradle.read_text()
if not re.search(r"(?m)^\s*ndkVersion\s*=", g):
    g = g.replace("android {", 'android {\n    ndkVersion = "27.0.12077973"', 1)
if "key.properties" not in g:
    if gradle.suffix != ".kts":
        sys.exit("Groovy build.gradle detected: please use the Kotlin DSL template (flutter create generates it).")
    g = 'import java.io.FileInputStream\nimport java.util.Properties\n\n' + g
    g = g.replace("android {", 'val keystoreProperties = Properties()\nval keystorePropertiesFile = rootProject.file("key.properties")\nif (keystorePropertiesFile.exists()) {\n    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n}\n\nandroid {', 1)
    g = re.sub(r'namespace\s*=\s*"[^"]+"', f'namespace = "{APP_ID}"', g)
    g = re.sub(r'applicationId\s*=\s*"[^"]+"', f'applicationId = "{APP_ID}"\n        manifestPlaceholders["admobAppId"] = (project.findProperty("ADMOB_APP_ID") as String?) ?: "{TEST_ADMOB_APP_ID}"', g)
    g = re.sub(r'minSdk\s*=\s*[^\n]+', 'minSdk = 23', g)
    signing = '''    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {'''
    g = g.replace("    buildTypes {", signing, 1)
    g = re.sub(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
               'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")\n            isMinifyEnabled = false\n            isShrinkResources = false\n            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")', g)
    gradle.write_text(g)
    print("patched", gradle)
(root / "app" / "proguard-rules.pro").write_text("-keep class io.flutter.** { *; }\n-keep class com.google.android.gms.ads.** { *; }\n")

m = manifest.read_text()
if "com.google.android.gms.ads.APPLICATION_ID" not in m:
    m = m.replace("<application", '<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>\n    <application', 1)
    m = re.sub(r'(<application[^>]*>)', r'\1\n        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="${admobAppId}"/>', m, 1)
    m = re.sub(r'(<activity[^>]*?)(\s*android:name=)', r'\1\2', m, 1)
    if "screenOrientation" not in m:
        m = m.replace("<activity", '<activity android:screenOrientation="sensorLandscape"', 1)
    manifest.write_text(m)
    print("patched", manifest)

# Keep the Android launcher Activity package aligned with namespace/applicationId.
# flutter create derives the Kotlin package from --org + --project-name, while
# this project intentionally uses the stable application id com.shadowdelivery.game.
activity_candidates = list((root / "app" / "src" / "main").rglob("MainActivity.kt"))
activity_candidates += list((root / "app" / "src" / "main").rglob("MainActivity.java"))
if not activity_candidates:
    sys.exit("MainActivity source not found under android/app/src/main")
for source in activity_candidates:
    suffix = source.suffix
    target_dir = root / "app" / "src" / "main" / ("kotlin" if suffix == ".kt" else "java") / pathlib.Path(*APP_ID.split("."))
    target_dir.mkdir(parents=True, exist_ok=True)
    target = target_dir / source.name
    source_text = source.read_text()
    source_text, count = re.subn(r"(?m)^package\s+[^\r\n]+", f"package {APP_ID}", source_text, count=1)
    if count == 0:
        source_text = f"package {APP_ID}\n\n" + source_text
    target.write_text(source_text)
    if source.resolve() != target.resolve():
        source.unlink()
    print("aligned launcher activity:", target.relative_to(root))

print("done")
