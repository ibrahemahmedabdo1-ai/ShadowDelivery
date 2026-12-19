@echo off
REM Production build. Fill the 3 AdMob ad-unit ids from YOUR AdMob console first.
if not exist android\key.properties (echo Missing android\key.properties - see android_config\key.properties.example & pause & exit /b 1)
set BANNER=ca-app-pub-XXXXXXXXXXXXXXXX/NNNNNNNNNN
set INTER=ca-app-pub-XXXXXXXXXXXXXXXX/NNNNNNNNNN
set REWARD=ca-app-pub-XXXXXXXXXXXXXXXX/NNNNNNNNNN
echo %BANNER% | find "XXXX" >nul && (echo Edit this file: put your real AdMob unit ids & pause & exit /b 1)
flutter build appbundle --release --dart-define=ADS_USE_TEST_IDS=false --dart-define=ADMOB_BANNER_ID=%BANNER% --dart-define=ADMOB_INTERSTITIAL_ID=%INTER% --dart-define=ADMOB_REWARDED_ID=%REWARD%
echo AAB: build\app\outputs\bundle\release\app-release.aab
pause
