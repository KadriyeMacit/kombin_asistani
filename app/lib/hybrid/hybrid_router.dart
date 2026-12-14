import 'package:firebase_ai/firebase_ai.dart';

import '../ai/model_provider.dart';
import 'on_device_channel.dart';

/// Yerel SDK'daki InferenceMode değerlerinin Dart karşılığı.
enum HybridMode { preferOnDevice, onlyOnDevice, preferInCloud, onlyInCloud }

enum InferenceSource { onDevice, cloud }

class HybridResult {
  const HybridResult(this.text, this.source, this.elapsed);

  final String text;
  final InferenceSource source;
  final Duration elapsed;
}

/// İsteği cihazdaki modele ya da buluta yönlendirir.
///
/// Bu sınıf SDK'nın parçası değil; Flutter'da hybrid inference'ı bugün
/// kurmanın bir yolu. Kurallar bilinçli olarak basit tutuldu.
class HybridRouter {
  HybridRouter({
    required this.onDevice,
    required this.models,
    this.maxOnDeviceChars = 2000,
  });

  final OnDeviceChannel onDevice;
  final ModelProvider models;

  /// Cihazdaki modelin istek sınırı 4000 token. Kaba bir karakter eşiğiyle
  /// uzun istekleri doğrudan buluta gönderiyoruz; kendi ölçümüne göre ayarla.
  final int maxOnDeviceChars;

  Future<HybridResult> run(
    String prompt, {
    HybridMode mode = HybridMode.preferOnDevice,
  }) async {
    final sw = Stopwatch()..start();

    Future<HybridResult> cloud() async {
      final res = await models
          .model(light: true)
          .generateContent([Content.text(prompt)]);
      return HybridResult(res.text ?? '', InferenceSource.cloud, sw.elapsed);
    }

    Future<HybridResult> device() async {
      final text = await onDevice.generate(
        prompt,
        cloudModel: models.lightModelName,
      );
      return HybridResult(text, InferenceSource.onDevice, sw.elapsed);
    }

    switch (mode) {
      case HybridMode.onlyInCloud:
        return cloud();
      case HybridMode.onlyOnDevice:
        return device();
      case HybridMode.preferOnDevice:
        final kisa = prompt.length <= maxOnDeviceChars;
        if (kisa && await onDevice.isAvailable()) {
          try {
            return await device();
          } catch (_) {
            // Kota (BUSY) ya da model hatası: buluta düş.
          }
        }
        return cloud();
      case HybridMode.preferInCloud:
        try {
          return await cloud();
        } catch (_) {
          return device(); // Çevrimdışı: cihazdaki modele düş.
        }
    }
  }
}
