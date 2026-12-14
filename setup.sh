#!/usr/bin/env bash
# Kombin Asistanı demo kurulumu. Bir kez çalıştır: ./setup.sh
# Gerekenler: Flutter (Dart 3.10+), Firebase CLI, flutterfire CLI.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"

echo "== 1/4 Paylaşılan şemalar =="
cd "$ROOT/shared"
dart pub get
dart run build_runner build --delete-conflicting-outputs

echo "== 2/4 Genkit sunucusu =="
cd "$ROOT/server"
dart pub get
dart run build_runner build --delete-conflicting-outputs

echo "== 3/4 Flutter uygulaması =="
cd "$ROOT/app"
# flutter create mevcut dosyaların üzerine yazmaz; yine de yedek alıyoruz.
BACKUP="$(mktemp -d)"
cp -R lib test "$BACKUP/"
flutter create --org com.kadriyemacit --project-name kombin_asistani \
  --platforms android,ios .
cp -R "$BACKUP/lib" "$BACKUP/test" .

flutter pub add firebase_core firebase_ai firebase_app_check \
  firebase_remote_config image_picker genkit
flutter pub add kombin_shared --path ../shared

# Android: hybrid inference için platform kanalı ve yerel bağımlılıklar.
KOTLIN_DIR=android/app/src/main/kotlin/com/kadriyemacit/kombin_asistani
mkdir -p "$KOTLIN_DIR"
cp native/MainActivity.kt "$KOTLIN_DIR/MainActivity.kt"

GRADLE=android/app/build.gradle.kts
perl -pi -e 's/minSdk\s*=\s*flutter\.minSdkVersion/minSdk = 26/' "$GRADLE"
if ! grep -q "firebase-ai-ondevice" "$GRADLE"; then
  cat >> "$GRADLE" <<'GRADLE_EOF'

// Firebase AI Logic hybrid inference (deneysel). Sürümler için:
// https://firebase.google.com/docs/ai-logic/hybrid/android/get-started
dependencies {
    implementation("com.google.firebase:firebase-ai:18.3.0")
    implementation("com.google.firebase:firebase-ai-ondevice:16.0.0-beta09")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
}
GRADLE_EOF
fi

# Yerel Genkit sunucusuna (http://10.0.2.2:8080) düz HTTP ile erişim.
MANIFEST=android/app/src/main/AndroidManifest.xml
if ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
  perl -pi -e 's#(\s*)<application#$1<uses-permission android:name="android.permission.INTERNET"/>\n$1<application#' "$MANIFEST"
fi
if ! grep -q "usesCleartextTraffic" "$MANIFEST"; then
  perl -pi -e 's#<application#<application android:usesCleartextTraffic="true"#' "$MANIFEST"
fi

# iOS: image_picker izin metinleri.
PLIST=ios/Runner/Info.plist
if [ -f "$PLIST" ] && [ -x /usr/libexec/PlistBuddy ]; then
  /usr/libexec/PlistBuddy -c "Add :NSPhotoLibraryUsageDescription string 'Kıyafet fotoğrafı seçmek için.'" "$PLIST" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :NSCameraUsageDescription string 'Kıyafet fotoğrafı çekmek için.'" "$PLIST" 2>/dev/null || true
fi

echo "== 4/4 Firebase =="
cat <<'NEXT'
Kurulum bitti. Sırada elle yapılacaklar var:

  cd app
  flutterfire configure        # lib/firebase_options.dart üretir
  flutter analyze

Ardından README.md içindeki "Firebase konsolu" adımlarını tamamla.
NEXT
