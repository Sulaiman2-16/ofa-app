# OFA app (Flutter, Android and iPhone)

Same screens, API and rules as the web app 2.0. Made for Flutter 3.50.

## Get the APK and IPA without a computer: GitHub
1. Create a **private** GitHub repository and upload everything in this folder, including the hidden `.github` folder.
2. Open **Actions**. The "Build apps" job starts by itself.
3. When it finishes, open **Releases** and download `OFA.apk`, `OFA.aab` (Google Play) and `OFA-unsigned.ipa`.

## On your own computer
    flutter pub get
    flutter run                      # on a connected phone
    flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
    flutter build ipa                # Mac with Xcode only

## iPhone signing
Apple requires a paid Apple Developer account to install an app on iPhones or publish it.
On a Mac open `ios/Runner.xcworkspace`, choose your team under Signing & Capabilities, then run `flutter build ipa`.

## Android signing (before Google Play)
Without a key the APK uses a test key: fine for trying the app, not accepted by Google Play. A build from another
machine may then need the old app uninstalled first. Create your key once and keep it safe:

    keytool -genkey -v -keystore android/upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

Then create `android/key.properties`:

    storeFile=upload.jks
    storePassword=...
    keyAlias=upload
    keyPassword=...

For GitHub builds add two repository secrets: `ANDROID_KEYSTORE_BASE64` (`base64 -w0 android/upload.jks`) and
`ANDROID_KEY_PROPERTIES` (the text of key.properties). Never commit either file.

## Settings: `lib/core.dart`, class Config
API address, app key, image cache and how long after kick-off an unplayed match stays in "Upcoming" (150 minutes).
Upload the web app 2.0 first: the app takes its small logos from `/web/img.php`. Without it, it loads the originals.

App ID: `com.olcards.ofa` (android/app/build.gradle.kts and ios/Runner.xcodeproj). If an OFA app is already in the
stores under another ID, change it to that one, or the stores will treat this as a new app.
New version: raise `version: 2.0.0+20` in pubspec.yaml (the number after + must go up every time).

Fonts: Alexandria and IBM Plex Sans Arabic, SIL Open Font License (texts in assets/fonts).
