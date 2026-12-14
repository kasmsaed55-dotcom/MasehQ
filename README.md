# Q-Scanner Pro

Offline document scanner (Flutter). Arabic and English.

## Build
GitHub Actions builds on every push: APK and AAB as artifacts, plus an unsigned iOS build check.
Locally: `flutter create --platforms=android,ios --org com.qasim --project-name q_scanner_pro .`,
then `python3 tool/configure.py && flutter pub get && flutter run`.

## Status (stage 1)
Implemented: scanning with edge detection, gallery import, PDF creation, ID front/back on A4,
list/grid, search, favorites, rename, trash, preview, print, share, themes, colors, page size.

Planned: PDF tools, OCR, editor, official letters, app lock, cloud sync, AI.

Not yet tested on a real device. Release builds use a temporary debug signature.
