# Setup

1. Install Flutter 3.22 or newer: https://docs.flutter.dev/get-started/install
2. Open a terminal inside this folder.
3. This repo ships only the Dart code. Generate the Android / iOS folders:

   ```
   flutter create --platforms=android,ios --org com.barakahtech --project-name noor_e_quran .
   ```

   If it overwrites `lib/main.dart`, `pubspec.yaml` or `test/`, restore ours:

   ```
   git checkout -- lib pubspec.yaml test
   ```

4. Add permissions to `android/app/src/main/AndroidManifest.xml`, inside `<manifest>` and above `<application>`:

   ```xml
   <uses-permission android:name="android.permission.INTERNET"/>
   <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
   ```

   Set `android:label="Noor e Quran"` on the `<application>` tag.

5. iOS only: add to `ios/Runner/Info.plist`:

   ```xml
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>Used for prayer times and the Qibla direction.</string>
   ```

6. Install packages and run on a real phone (the compass needs a real device):

   ```
   flutter pub get
   flutter run
   ```

7. Release build for the Play Store:

   ```
   flutter build appbundle --release
   ```

You need a signing key and a Google Play developer account to publish.
