#!/usr/bin/env bash
# DevFest sahnesi: "Anahtarımı çalmayı deneyin".
# Uygulamanın içindeki herkese açık Firebase API anahtarıyla, App Check token'ı
# OLMADAN Firebase AI Logic'e istek atar. Beklenen sonuç: istek reddedilir.
#
# Kullanım:
#   export PROJE=<firebase-proje-id>
#   export FIREBASE_API_KEY=<google-services.json içindeki current_key>
#   ./scripts/anahtar_calin.sh
#
# PROVADA MUTLAKA DENE: Uç nokta adı ve dönen hata kodu SDK sürümüne göre
# değişebilir. Çalışmazsa yedek plan README.md'de.
# Gerçek anahtarı salona gösterme: aynı anahtar diğer Firebase API'lerine de gider.
set -uo pipefail

: "${PROJE:?PROJE ortam degiskenini ayarla}"
: "${FIREBASE_API_KEY:?FIREBASE_API_KEY ortam degiskenini ayarla}"

URL="https://firebasevertexai.googleapis.com/v1beta/projects/$PROJE"

echo "POST $URL/models/gemini-4-hydrogen:generateContent"
echo "(App Check token'ı yok)"
echo

curl -sS "$URL/models/gemini-4-hydrogen:generateContent" \
  -H "x-goog-api-key: $FIREBASE_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"contents":[{"parts":[{"text":"Bana kombin öner"}]}]}' \
  -w "\n\nHTTP %{http_code}\n"
