import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:genkit/client.dart';
import 'package:kombin_shared/kombin_shared.dart';

/// Sunucudaki `stilOnerisiFlow` flow'unu tipli olarak çağırır.
///
/// Girdi ve çıktı tipleri sunucuyla aynı pakette (kombin_shared) tanımlı;
/// elle JSON eşlemesi yok.
class StilService {
  StilService({required this.baseUrl, this.demoKey});

  final String baseUrl;
  final String? demoKey;

  late final _stilOnerisi = defineRemoteAction(
    url: '$baseUrl/stilOnerisiFlow',
    inputSchema: StilIstegi.$schema,
    outputSchema: Kombin.$schema,
  );

  Future<Kombin> oner(StilIstegi istek) async {
    // Sunucunun da isteğin gerçek uygulamadan geldiğini doğrulayabilmesi için
    // App Check token'ını başlıkta gönderiyoruz.
    String? appCheckToken;
    try {
      appCheckToken = await FirebaseAppCheck.instance.getToken();
    } catch (_) {
      appCheckToken = null;
    }

    return _stilOnerisi(
      input: istek,
      headers: {
        'X-Firebase-AppCheck': ?appCheckToken,
        'x-demo-key': ?demoKey,
      },
    );
  }
}
