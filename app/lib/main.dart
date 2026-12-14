import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'ai/kiyafet_etiketleyici.dart';
import 'ai/model_provider.dart';
import 'firebase_options.dart'; // `flutterfire configure` üretir
import 'gardirop.dart';
import 'genkit/stil_service.dart';
import 'hybrid/hybrid_router.dart';
import 'hybrid/on_device_channel.dart';
import 'screens/aciklama_screen.dart';
import 'screens/etiket_screen.dart';
import 'screens/stil_screen.dart';

/// Genkit sunucusunun adresi. Android emülatöründe 10.0.2.2 bilgisayarın
/// localhost'udur. Gerçek cihaz ya da Cloud Run için:
/// flutter run --dart-define=GENKIT_URL=https://...
const genkitUrl = String.fromEnvironment(
  'GENKIT_URL',
  defaultValue: 'http://10.0.2.2:8080',
);
const demoKey = String.fromEnvironment('DEMO_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // AI Logic istekleri App Check token'ı ile gider. Debug sağlayıcı yalnızca
  // yerel geliştirme içindir: ilk çalıştırmada loglara düşen debug token'ı
  // Firebase konsolunda App Check > Manage debug tokens altına eklenmeli.
  // firebase_app_check 0.5.0+: provider nesneleri, providerAndroid/providerApple.
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
    providerApple: kDebugMode
        ? const AppleDebugProvider()
        : const AppleAppAttestProvider(),
  );

  final models = await ModelProvider.create();
  runApp(KombinApp(models: models));
}

class KombinApp extends StatefulWidget {
  const KombinApp({super.key, required this.models});

  final ModelProvider models;

  @override
  State<KombinApp> createState() => _KombinAppState();
}

class _KombinAppState extends State<KombinApp> {
  final _gardirop = Gardirop();
  late final _etiketleyici = KiyafetEtiketleyici(widget.models);
  late final _stil = StilService(
    baseUrl: genkitUrl,
    demoKey: demoKey.isEmpty ? null : demoKey,
  );
  late final _router = HybridRouter(
    onDevice: OnDeviceChannel(),
    models: widget.models,
  );
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      EtiketScreen(etiketleyici: _etiketleyici, gardirop: _gardirop),
      StilScreen(service: _stil, gardirop: _gardirop),
      AciklamaScreen(router: _router),
    ];
    return MaterialApp(
      title: 'Kombin Asistanı',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFB020),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Kombin Asistanı'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text(widget.models.modelName)),
            ),
          ],
        ),
        body: SafeArea(child: IndexedStack(index: _index, children: pages)),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.sell_outlined),
              label: 'Etiketle',
            ),
            NavigationDestination(
              icon: Icon(Icons.checkroom_outlined),
              label: 'Kombin',
            ),
            NavigationDestination(
              icon: Icon(Icons.offline_bolt_outlined),
              label: 'Açıklama',
            ),
          ],
        ),
      ),
    );
  }
}
