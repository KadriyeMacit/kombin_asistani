import 'dart:io';

import 'package:genkit/genkit.dart';
import 'package:genkit/io.dart';
import 'package:genkit_google_genai/genkit_google_genai.dart';
import 'package:kombin_server/tools.dart';
import 'package:kombin_shared/kombin_shared.dart';
import 'package:logging/logging.dart';

/// İstek başına yetkilendirme.
///
/// Demo için basit bir paylaşılan anahtar kontrolü yapar (DEMO_KEY ortam
/// değişkeni). Canlıda burada Firebase Auth kimlik token'ı ve
/// `X-Firebase-AppCheck` başlığındaki App Check token'ı doğrulanmalı.
Future<Map<String, dynamic>> demoAuth(RequestData request) async {
  final beklenen = Platform.environment['DEMO_KEY'];
  if (beklenen == null || beklenen.isEmpty) return {};
  if (request.headers['x-demo-key'] != beklenen) {
    throw GenkitException('Unauthorized', status: StatusCode.unauthenticated);
  }
  return {'demo': true};
}

Future<void> main() async {
  // GEMINI_API_KEY ortam değişkeninden okunur; anahtar sunucuda kalır.
  final ai = Genkit(plugins: [googleAI()]);

  registerTools(ai);

  final stilOnerisiFlow = ai.defineFlow(
    name: 'stilOnerisiFlow',
    inputSchema: StilIstegi.$schema,
    outputSchema: Kombin.$schema,
    fn: (input, _) async {
      final res = await ai.generate(
        model: googleAI.gemini('gemini-flash-latest'),
        prompt: '''
Sen bir stil asistanısın. Kullanıcının gardırobundan bir kombin öner.

Etkinlik: ${input.etkinlik}
Şehir: ${input.sehir}
Gardırop:
${input.gardirop.map((p) => '- $p').join('\n')}

Kurallar:
- Önce havaDurumu tool'u ile şehrin havasına bak.
- "parcalar" alanına yalnızca gardıroptaki parçaları yaz.
- Kombinde eksik bir parça varsa katalogAra tool'u ile ara ve bulduğun tek
  parçayı "eksikParca" alanına yaz; eksik yoksa bu alanı boş bırak.
- "gerekce" alanında hava durumunu ve etkinliği anarak iki cümleyle açıkla.
- Türkçe yanıt ver.
''',
        // genkit 1.0.x: `toolNames`. Daha eski sürümlerde ve bazı
        // dokümanlarda bu parametre `tools` olarak geçer.
        toolNames: ['havaDurumu', 'katalogAra'],
        outputSchema: Kombin.$schema,
        use: [retry(maxRetries: 2)],
      );

      final kombin = res.output;
      if (kombin == null) {
        throw GenkitException(
          'Model şemaya uygun bir yanıt üretmedi.',
          status: StatusCode.internal,
        );
      }
      return kombin;
    },
  );

  Logger.root.onRecord.listen((r) => stdout.writeln(r));

  final router = GenkitRouter()
    ..addAction(stilOnerisiFlow, contextProvider: demoAuth);

  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  await router.serve(port: port); // POST /stilOnerisiFlow
}
