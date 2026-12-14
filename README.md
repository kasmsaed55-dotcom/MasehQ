# Q-Scanner Pro

Offline document scanner (Flutter). Arabic and English.

## Build
GitHub Actions builds on every push: APK and AAB as artifacts, plus an unsigned iOS build check.
Locally: `flutter create --platforms=android,ios --org com.qasim --project-name q_scanner_pro .`,
then `python3 tool/configure.py && flutter pub get && flutter run`.

## Status (1.1)
Implemented: scanning, gallery import, ID sheet, list/grid, search (name and OCR text), favorites, trash,
Arabic/English OCR, page editor (reorder, rotate, filters, signature, watermark, numbering, quality),
PDF import and merge, official letter drafts, QR read and create, PIN and fingerprint lock, themes.

PDF editing and merging re-render pages as images.

Planned: cloud sync, AI and translation, Word and Excel export, folders and tags, file encryption.

Not yet tested on a real device.
