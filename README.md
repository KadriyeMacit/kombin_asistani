# Kombin Asistanı

DevFest İstanbul konuşması "Building Production GenAI Apps: Firebase AI Logic,
Genkit & Hybrid Inference" için demo projesi.

> Bu kod Flutter ve Dart SDK'sı olmayan bir ortamda yazıldı; derlenmedi ve
> çalıştırılmadı. İlk iş `./setup.sh` ve ardından `flutter analyze` /
> `dart analyze` çalıştırıp çıkan hataları düzelt. Hata çıkma ihtimali en
> yüksek yerler en altta listeli.

## Yapı

| Klasör | Ne | Konuşmadaki bölüm |
| --- | --- | --- |
| `shared/` | Uygulama ve sunucunun ortak şemaları (schemantic) | Genkit |
| `app/` | Flutter uygulaması | AI Logic, Genkit istemcisi, hybrid yönlendirici |
| `app/native/MainActivity.kt` | Android platform kanalı (hybrid SDK) | Hybrid inference |
| `server/` | Dart Genkit sunucusu: flow + tool'lar | Genkit |

## Kurulum

```bash
./setup.sh                 # pub get, build_runner, flutter create, Android yamaları
cd app && flutterfire configure
```

### Firebase konsolu

1. **AI Logic**: AI Services > AI Logic sayfasında Gemini Developer API'yi etkinleştir.
2. **App Check**: Android için Play Integrity, iOS için App Attest kaydet. Uygulamayı
   debug modda bir kez çalıştır, loglardaki debug token'ı App Check > Manage debug
   tokens altına ekle.
3. **Remote Config**: `model_name` ve `light_model_name` parametrelerini ekle
   (varsayılanlar kodda: `gemini-4-hydrogen`, `gemini-3.5-flash-lite`).

### Sunucu

```bash
cd server
export GEMINI_API_KEY=...        # aistudio.google.com/apikey
export DEMO_KEY=devfest          # isteğe bağlı; verirsen uygulamaya da ver
dart run bin/main.dart           # http://localhost:8080/stilOnerisiFlow

# Developer UI ile (trace'leri göstermek için):
genkit start -- dart run bin/main.dart
```

Hızlı deneme:

```bash
curl -X POST http://localhost:8080/stilOnerisiFlow \
  -H 'Content-Type: application/json' -H 'x-demo-key: devfest' \
  -d '{"data":{"etkinlik":"Yarın akşam düğün","sehir":"İstanbul","gardirop":["zümrüt yeşili midi boy saten elbise","bej topuklu ayakkabı"]}}'
```

### Uygulama

```bash
cd app
flutter run --dart-define=DEMO_KEY=devfest
# Gerçek cihazda: --dart-define=GENKIT_URL=http://<bilgisayarın-ip'si>:8080
```

## Sahne akışı

**Açılış · el kaldırma**
"Gemini'ye API çağrısı attınız mı?" Sonra tıkla: "Canlıya aldınız mı?"

**Canlı an · Anahtarımı çalın**
```bash
export PROJE=<proje-id> FIREBASE_API_KEY=<google-services.json'daki anahtar>
./scripts/anahtar_calin.sh
```
Önce salon oylasın: çalışır mı? İstek App Check token'ı olmadığı için reddedilmeli.
Provada dönen kodu not al. Betik beklenmedik bir sonuç verirse yedek: uygulamayı
debug token'ı konsola kayıtlı OLMAYAN bir emülatörde çalıştır; Etiketle sekmesi
hata verir. Gerçek anahtarı ekrana yansıtma.

**Demo 1 · AI Logic (Etiketle sekmesi)**
Ön sıradan bir gönüllünün kombinini kamerayla çek (izin al; fotoğraf Gemini'ye
gider, uygulama saklamaz). Aynı anda iki çağrı gider: structured output çipleri ve
akan tarif. Salona "doğru bildi mi?" diye sor. Yedek: galerideki hazır fotoğraf.
Kod: `app/lib/ai/kiyafet_etiketleyici.dart`.

**Demo 2 · Genkit (Kombin sekmesi)**
Salondan bir etkinlik ve bir şehir iste, "Örnek gardırop yükle" > "Kombin öner".
Developer UI'da trace'i aç: `havaDurumu` ve `katalogAra`. Başka bir şehirle tekrar
dene. `havaDurumu` 12 şehir için sabit veri döndürür (istanbul, ankara, izmir,
antalya, bursa, eskisehir, trabzon, erzurum, adana, konya, gaziantep, mugla);
diğerlerinde "hava durumu bilinmiyor" der. Kod: `server/bin/main.dart`,
`server/lib/tools.dart`, `app/lib/genkit/stil_service.dart`.

**Demo 3 · Hybrid (Açıklama sekmesi)**
Gemini Nano destekleyen bir Android cihaz gerekir (emülatörde model çoğunlukla
UNAVAILABLE döner). Her üretimden önce salon tahmin etsin: cihaz mı, bulut mu?
"Önce cihaz" ile üret, uçak modunu aç, tekrar üret. Sonra "Yalnız bulut" seçip
hatayı göster. Metni Türkçe yapıp çıktı kalitesini karşılaştır.
Kod: `app/lib/hybrid/hybrid_router.dart`, `app/native/MainActivity.kt`.

Yedek plan: her demonun ekran kaydını önceden al; salon ağı çökerse onu oynat.

## Derleme durumu (12 Aralık 2026)

Flutter 3.47.7 / Dart 3.13.5 ile `derle_ve_kontrol_et.command` çalıştırıldı:
`dart analyze` (shared, server) ve `flutter analyze` (app) hatasız,
`flutter build apk --debug` başarılı. Paket sürümleri: firebase_ai 5.2.0,
firebase_app_check 0.5.2, genkit 1.0.3; Android'de firebase-ai 18.3.0 ve
firebase-ai-ondevice 16.0.0-beta09.

Derlemede düzeltilenler:
- firebase_app_check 0.5.0 `androidProvider`/`appleProvider` parametrelerini
  kaldırdı; `providerAndroid`/`providerApple` ve provider nesneleri kullanılıyor.
- `OnDeviceModelStatus` ve `DownloadStatus` iki pakette birden var; Kotlin'de
  açık import şart. `FirebaseAIOnDevice.checkStatus()/download()` kullanımdan
  kaldırıldı olarak işaretli ama çalışıyor.

Hâlâ yapılacaklar:
- `app/lib/firebase_options.dart` şu an GEÇİCİ bir dosya; uygulama açılışta hata
  verir. `cd app && flutterfire configure` ile gerçeğini üret.
- Uygulama derlendi ama Firebase'e bağlı olarak cihazda çalıştırılmadı.
- `scripts/anahtar_calin.sh` uç noktası provada doğrulanmalı.
- Sunucu yetkilendirmesi yalnızca paylaşılan anahtarı kontrol eder; App Check
  token'ı sunucuda doğrulanmıyor.
