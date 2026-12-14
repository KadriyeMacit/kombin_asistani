#!/bin/zsh -l
# Kombin Asistanı: kurulum + analiz + Android debug derlemesi.
# Çift tıkla çalışır; çıktı derleme_log.txt dosyasına da yazılır.
cd "$(dirname "$0")"
# Flutter SDK: önce ~/development/flutter, yoksa PATH'teki flutter.
for d in "$HOME/development/flutter/bin" "$HOME/development/flutter-3.41.9/bin"; do
  if [ -x "$d/flutter" ]; then export PATH="$d:$PATH"; break; fi
done
export PATH="$HOME/.pub-cache/bin:$PATH"
LOG="$PWD/derleme_log.txt"
: > "$LOG"
adim() { echo "\n===== $1 ($(date +%H:%M:%S))" | tee -a "$LOG"; }

adim "Sürümler"
{ which flutter dart; flutter --version; dart --version; } 2>&1 | tee -a "$LOG"

adim "setup.sh"
bash ./setup.sh 2>&1 | tee -a "$LOG"
echo "setup.sh çıkış kodu: ${pipestatus[1]}" | tee -a "$LOG"

if [ -d app ] && [ ! -f app/lib/firebase_options.dart ]; then
  adim "firebase_options.dart yok: analiz için geçici dosya yazılıyor"
  cat > app/lib/firebase_options.dart <<'DART'
// GEÇİCİ: `flutterfire configure` bu dosyanın üzerine yazacak.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('flutterfire configure çalıştırılmadı.');
}
DART
fi

adim "dart analyze: shared"
(cd shared && dart analyze) 2>&1 | tee -a "$LOG"
adim "dart analyze: server"
(cd server && dart analyze) 2>&1 | tee -a "$LOG"
adim "flutter analyze: app"
(cd app && flutter analyze) 2>&1 | tee -a "$LOG"
adim "flutter build apk --debug (Kotlin dahil)"
(cd app && flutter build apk --debug) 2>&1 | tee -a "$LOG"
echo "build çıkış kodu: ${pipestatus[1]}" | tee -a "$LOG"
adim "BİTTİ"
