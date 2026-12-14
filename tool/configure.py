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
plist.write_bytes(plistlib.dumps(data))
