import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

/// Model adlarını Remote Config'ten okur. Bir model kapatıldığında uygulamayı
/// yeniden yayınlamadan konsoldan değiştirilebilir.
class ModelProvider {
  ModelProvider._(this._rc);

  final FirebaseRemoteConfig _rc;

  static Future<ModelProvider> create() async {
    final rc = FirebaseRemoteConfig.instance;
    await rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(hours: 1),
      ),
    );
    await rc.setDefaults(const {
      'model_name': 'gemini-4-hydrogen',
      'light_model_name': 'gemini-3.5-flash-lite',
    });
    try {
      await rc.fetchAndActivate();
    } catch (_) {
      // Çevrimdışıysak varsayılan değerlerle devam et.
    }
    return ModelProvider._(rc);
  }

  String get modelName => _rc.getString('model_name');
  String get lightModelName => _rc.getString('light_model_name');

  /// Sınırlı kullanımlı App Check token'ları: her istek için yeni token
  /// üretilir. Konsoldaki replay protection ile birlikte çalışır.
  FirebaseAI get _ai => FirebaseAI.googleAI(useLimitedUseAppCheckTokens: true);

  GenerativeModel model({
    Content? systemInstruction,
    GenerationConfig? generationConfig,
    bool light = false,
  }) {
    return _ai.generativeModel(
      model: light ? lightModelName : modelName,
      systemInstruction: systemInstruction,
      generationConfig: generationConfig,
    );
  }
}
