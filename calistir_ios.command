#!/bin/zsh -l
# Kombin Asistanı: Firebase'e bağla ve iOS Simulator'da çalıştır.
# Çift tıkla. Sorular Terminal'de sorulur; cevapları sen verirsin.
cd "$(dirname "$0")"
for d in "$HOME/development/flutter/bin" "$HOME/development/flutter-3.41.9/bin"; do
  if [ -x "$d/flutter" ]; then export PATH="$d:$PATH"; break; fi
done
export PATH="$HOME/.pub-cache/bin:$PATH"
LOG="$PWD/calistir_log.txt"; : > "$LOG"
baslik() { echo "\n\033[1;33m===== $1\033[0m" | tee -a "$LOG"; }
devam() { echo "\n👉 $1"; read "?Hazır olunca Enter'a bas... "; }

baslik "1/6 Firebase CLI"
if ! command -v firebase >/dev/null; then
  echo "Firebase CLI yok, kuruluyor (npm)..." | tee -a "$LOG"
  npm install -g firebase-tools 2>&1 | tee -a "$LOG"
fi
firebase --version 2>&1 | tee -a "$LOG"
if ! firebase projects:list >/dev/null 2>&1; then
  echo "Google hesabınla giriş gerekiyor; tarayıcı açılacak."
  firebase login
fi

baslik "2/6 FlutterFire CLI"
command -v flutterfire >/dev/null || dart pub global activate flutterfire_cli 2>&1 | tee -a "$LOG"

baslik "3/6 Firebase projesine bağlan"
if grep -q "GEÇİCİ" app/lib/firebase_options.dart 2>/dev/null; then
  echo "Listeden '<create a new project>' seçip bir ad ver (örn. kombin-asistani-devfest)."
  echo "Platform sorusunda android ve ios seçili kalsın."
  (cd app && flutterfire configure --platforms=android,ios)
else
  echo "firebase_options.dart zaten gerçek; bu adım atlanıyor." | tee -a "$LOG"
fi
grep -q "GEÇİCİ" app/lib/firebase_options.dart && { echo "flutterfire configure tamamlanmadı, çıkılıyor." | tee -a "$LOG"; exit 1; }
PROJE=$(grep -m1 -o "projectId: '[^']*'" app/lib/firebase_options.dart | cut -d"'" -f2)
echo "Proje: $PROJE" | tee -a "$LOG"

baslik "4/6 Konsolda AI Logic'i aç"
echo "Tarayıcıda şu sayfa açılıyor: https://console.firebase.google.com/project/$PROJE/ailogic"
open "https://console.firebase.google.com/project/$PROJE/ailogic"
devam "'Get started' > 'Gemini Developer API' seçip etkinleştir."

baslik "5/6 Genkit sunucusu (isteğe bağlı, Demo 2 için)"
echo "Gemini API anahtarını yapıştır (aistudio.google.com/apikey). Boş bırakırsan sunucu başlamaz."
read -s "?GEMINI_API_KEY: " GKEY; echo
if [ -n "$GKEY" ]; then
  (cd server && GEMINI_API_KEY="$GKEY" dart run bin/main.dart > ../genkit_log.txt 2>&1 &)
  echo "Genkit sunucusu arka planda başladı: http://localhost:8080 (log: genkit_log.txt)" | tee -a "$LOG"
else
  echo "Genkit atlandı; Kombin sekmesi bağlantı hatası verecek." | tee -a "$LOG"
fi
unset GKEY

baslik "6/6 iOS Simulator"
# Firebase iOS SDK 13 için iOS 16 hedefi; yerel Genkit sunucusuna HTTP izni.
[ -f app/ios/Podfile ] || (cd app && flutter build ios --config-only --no-codesign 2>&1 | tee -a "$LOG")
perl -pi -e "s/^#?\s*platform :ios, '[0-9.]+'/platform :ios, '16.0'/" app/ios/Podfile
PL=app/ios/Runner/Info.plist
/usr/libexec/PlistBuddy -c "Add :NSAppTransportSecurity dict" "$PL" 2>/dev/null
/usr/libexec/PlistBuddy -c "Add :NSAppTransportSecurity:NSAllowsLocalNetworking bool true" "$PL" 2>/dev/null
open -a Simulator
echo "Simulator açılıyor..."; sleep 8
xcrun simctl list devices booted 2>&1 | tee -a "$LOG"
echo "\nUygulama başlıyor. İlk iOS derlemesi (pod install dahil) 5-10 dakika sürebilir."
echo "Loglarda 'App Check debug token' satırı çıkınca o değeri Firebase konsolunda"
echo "App Check > Apps > iOS uygulaması > Manage debug tokens altına ekle."
cd app && flutter run -d iPhone --dart-define=GENKIT_URL=http://localhost:8080 2>&1 | tee -a "$LOG"
