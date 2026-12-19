# Google Play release checklist (all steps below are YOURS to do - none were executed here)
1. [ ] Create AdMob account + app (Android) -> real App ID into `android/gradle.properties` (`ADMOB_APP_ID=`) and 3 ad unit ids into `build_release.bat`.
2. [ ] Create upload keystore: `keytool -genkeypair -v -keystore android/shadow_delivery_upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias shadow_delivery`; fill `android/key.properties` (see android_config/). Back it up offline.
3. [ ] `setup_windows.bat` (creates android/, patches Gradle/Manifest, runs validate + analyze + test).
4. [ ] `build_release.bat` -> `build/app/outputs/bundle/release/app-release.aab`.
5. [ ] Play Console: create app, enable Play App Signing, upload AAB to Internal testing first.
6. [ ] Data safety: declare Advertising ID / device or other IDs collected by AdMob; progress is stored locally only.
7. [ ] Content rating questionnaire (cartoon violence: none; ads: yes). Target audience: 13+ (NOT kids/Families - ads policy differs).
8. [ ] Privacy policy URL (required because of ads). UMP consent form must be configured in AdMob > Privacy & messaging (EEA/UK).
9. [ ] Store listing: icon 512x512, feature graphic 1024x500, >= 2 landscape phone screenshots, short/full description (AR + EN).
10. [ ] Test on a real device with test ads, then confirm production ads are NOT shown to your own device while testing (use AdMob test devices).
11. [ ] Updates: bump `version: x.y.z+N`, add CHANGELOG entry, rebuild AAB, upload. Remote Config / Asset Links are optional and not wired.
