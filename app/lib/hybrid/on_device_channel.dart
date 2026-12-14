import 'package:flutter/services.dart';

/// Android tarafındaki Firebase AI Logic hybrid SDK'sına açılan platform
/// kanalı (bkz. android/.../MainActivity.kt). firebase_ai Flutter eklentisi
/// hybrid modu sunmadığı için köprüyü kendimiz kuruyoruz.
class OnDeviceChannel {
  static const _channel = MethodChannel('kombin_asistani/on_device');

  /// AVAILABLE | DOWNLOADABLE | DOWNLOADING | UNAVAILABLE
  Future<String> status() async {
    try {
      return await _channel.invokeMethod<String>('status') ?? 'UNAVAILABLE';
    } on MissingPluginException {
      return 'UNAVAILABLE'; // iOS, web ya da kanalın olmadığı platformlar
    } on PlatformException {
      return 'UNAVAILABLE';
    }
  }

  Future<bool> isAvailable() async => await status() == 'AVAILABLE';

  /// SDK modeli kendiliğinden indirmez; indirmeyi uygulama başlatır.
  Future<void> download() => _channel.invokeMethod<void>('download');

  /// [mode]: ONLY_ON_DEVICE | PREFER_ON_DEVICE | PREFER_IN_CLOUD | ONLY_IN_CLOUD
  Future<String> generate(
    String prompt, {
    required String cloudModel,
    String mode = 'ONLY_ON_DEVICE',
  }) async {
    final text = await _channel.invokeMethod<String>('generate', {
      'prompt': prompt,
      'cloudModel': cloudModel,
      'mode': mode,
    });
    return text ?? '';
  }
}
