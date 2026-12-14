"""Applies app settings to the platform folders created by `flutter create`."""
import pathlib
import plistlib
import re

manifest = pathlib.Path('android/app/src/main/AndroidManifest.xml')
manifest.write_text(re.sub(r'android:label="[^"]*"', 'android:label="Q-Scanner Pro"',
                           manifest.read_text()))

plist = pathlib.Path('ios/Runner/Info.plist')
data = plistlib.loads(plist.read_bytes())
data['CFBundleDisplayName'] = 'Q-Scanner Pro'
data['NSCameraUsageDescription'] = 'الكاميرا تستخدم لمسح المستندات'
data['NSPhotoLibraryUsageDescription'] = 'لاستيراد صور المستندات'
data['NSFaceIDUsageDescription'] = 'لفتح التطبيق'
plist.write_bytes(plistlib.dumps(data))

# Biometrics need a FragmentActivity.
activity = next(pathlib.Path('android/app/src/main/kotlin').rglob('MainActivity.kt'))
activity.write_text(activity.read_text().replace('FlutterActivity', 'FlutterFragmentActivity'))
manifest.write_text(manifest.read_text().replace(
    '<application',
    '<uses-permission android:name="android.permission.CAMERA"/>\n'
    '    <uses-permission android:name="android.permission.USE_BIOMETRIC"/>\n'
    '    <application', 1))

# The ML Kit document scanner requires Android 6 (API 23).
gradle = next(p for p in map(pathlib.Path, ('android/app/build.gradle.kts',
                                            'android/app/build.gradle')) if p.exists())
text, count = re.subn(r'(minSdk(?:Version)?\s*=?\s*)flutter\.minSdkVersion', r'\g<1>23',
                      gradle.read_text())
assert count == 1, 'minSdk line not found'
gradle.write_text(text)

# Newer plugins need a newer Kotlin than the Flutter template provides.
settings = next(p for p in map(pathlib.Path, ('android/settings.gradle.kts',
                                              'android/settings.gradle')) if p.exists())
text, count = re.subn(r'(org\.jetbrains\.kotlin\.android"\)?\s+version\s+")[^"]+',
                      r'\g<1>2.1.0', settings.read_text())
assert count == 1, 'Kotlin version line not found'
settings.write_text(text)

# The camera libraries need a newer Android Gradle plugin and Gradle.
text, count = re.subn(r'(com\.android\.application"\)?\s+version\s+")[^"]+',
                      r'\g<1>8.7.3', settings.read_text())
assert count == 1, 'Android plugin version line not found'
settings.write_text(text)
wrapper = pathlib.Path('android/gradle/wrapper/gradle-wrapper.properties')
text, count = re.subn(r'gradle-[\d.]+-(all|bin)\.zip', r'gradle-8.9-\1.zip', wrapper.read_text())
assert count == 1, 'Gradle version line not found'
wrapper.write_text(text)

# Compress native libraries so the APK stays small enough to send directly.
gradle.write_text(gradle.read_text()
                  + '\nandroid { packaging { jniLibs { useLegacyPackaging = true } } }\n')
