@echo off
REM One-time setup on Windows (requires Flutter SDK + Python on PATH)
if not exist android flutter create --platforms=android --org com.shadowdelivery --project-name shadow_delivery .
python tool\configure_android.py
flutter pub get
dart run tool\validate_levels.dart
flutter analyze
flutter test
pause
