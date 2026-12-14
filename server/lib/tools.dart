import 'package:genkit/genkit.dart';
import 'package:schemantic/schemantic.dart';

part 'tools.g.dart';

@Schema()
abstract class $SehirInput {
  String get sehir;
}

@Schema()
abstract class $KatalogInput {
  /// ust | alt | elbise | dis_giyim | ayakkabi | aksesuar
  String get tur;
  String get renk;
}

/// Sahnede ağ sürprizi yaşamamak için sabit veri. Gerçek uygulamada burada
/// bir hava durumu API'si çağrılır.
const _hava = <String, String>{
  'istanbul': '11°C, yağmurlu ve rüzgârlı',
  'ankara': '4°C, açık ve soğuk',
  'izmir': '17°C, parçalı bulutlu',
  'antalya': '21°C, güneşli',
  'bursa': '9°C, sisli',
  'eskisehir': '3°C, kuru ve soğuk',
  'trabzon': '12°C, sağanak yağışlı',
  'erzurum': '-8°C, karlı',
  'adana': '19°C, açık',
  'konya': '2°C, ayazlı',
  'gaziantep': '10°C, bulutlu',
  'mugla': '18°C, güneşli ve rüzgârlı',
};

/// "İstanbul", "ISTANBUL", "Eskişehir" gibi yazımları aynı anahtara indirger.
/// Dart'ta 'İ'.toLowerCase() "i̇" (noktalı i + birleşik nokta) döndürdüğü için
/// Türkçe harfleri önce elle sadeleştiriyoruz.
String _sehirAnahtari(String sehir) {
  const tr = {
    'İ': 'i', 'I': 'i', 'ı': 'i', 'Ş': 's', 'ş': 's', 'Ğ': 'g', 'ğ': 'g',
    'Ü': 'u', 'ü': 'u', 'Ö': 'o', 'ö': 'o', 'Ç': 'c', 'ç': 'c',
  };
  final sade = sehir.trim().split('').map((c) => tr[c] ?? c).join();
  return sade.toLowerCase();
}

const _katalog = <Map<String, String>>[
  {'tur': 'dis_giyim', 'renk': 'bej', 'ad': 'Bej trençkot'},
  {'tur': 'dis_giyim', 'renk': 'siyah', 'ad': 'Siyah yün kaban'},
  {'tur': 'ayakkabi', 'renk': 'siyah', 'ad': 'Siyah deri bot'},
  {'tur': 'ayakkabi', 'renk': 'beyaz', 'ad': 'Beyaz spor ayakkabı'},
  {'tur': 'aksesuar', 'renk': 'lacivert', 'ad': 'Lacivert şemsiye'},
  {'tur': 'aksesuar', 'renk': 'altın', 'ad': 'Altın rengi ince kolye'},
  {'tur': 'ust', 'renk': 'beyaz', 'ad': 'Beyaz saten gömlek'},
  {'tur': 'alt', 'renk': 'siyah', 'ad': 'Siyah kumaş pantolon'},
];

/// Flow'ların kullandığı tool'ları kaydeder. Model bunları adlarıyla çağırır.
void registerTools(Genkit ai) {
  ai.defineTool(
    name: 'havaDurumu',
    description: 'Bir şehrin bugünkü hava durumunu döndürür.',
    inputSchema: SehirInput.$schema,
    outputSchema: .string(),
    fn: (input, _) async {
      final hava = _hava[_sehirAnahtari(input.sehir)];
      return .response(hava ?? '15°C, hava durumu bilinmiyor');
    },
  );

  ai.defineTool(
    name: 'katalogAra',
    description:
        'Mağaza kataloğunda tür ve renge göre parça arar. Gardıropta eksik '
        'olan bir parçayı önermek için kullan.',
    inputSchema: KatalogInput.$schema,
    outputSchema: .string(),
    fn: (input, _) async {
      final renk = input.renk.toLowerCase().trim();
      final ayniTur = _katalog.where((p) => p['tur'] == input.tur).toList();
      final tam = ayniTur.where((p) => p['renk'] == renk).toList();
      final sonuc = tam.isNotEmpty ? tam : ayniTur;
      if (sonuc.isEmpty) return .response('Katalogda uygun parça yok.');
      return .response(sonuc.map((p) => p['ad']).join(', '));
    },
  );
}
