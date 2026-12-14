/// Flutter uygulaması ile Genkit sunucusunun ortak kullandığı tipler.
///
/// `dart run build_runner build` çalışınca `kombin_shared.g.dart` üretilir ve
/// `Kiyafet`, `StilIstegi`, `Kombin` sınıfları (fromJson / toJson / $schema)
/// kullanılabilir hale gelir.
library;

import 'package:schemantic/schemantic.dart';

part 'kombin_shared.g.dart';

/// AI Logic'in bir fotoğraftan çıkardığı kıyafet bilgisi.
@Schema()
abstract class $Kiyafet {
  /// ust | alt | elbise | dis_giyim | ayakkabi | aksesuar
  String get tur;
  String get renk;
  List<String> get etiketler;
  String get aciklama;
}

/// Genkit flow'unun girdisi.
@Schema()
abstract class $StilIstegi {
  String get etkinlik;
  String get sehir;

  /// Gardıroptaki parçaların kısa tarifleri, örn. "lacivert blazer ceket".
  List<String> get gardirop;
}

/// Genkit flow'unun çıktısı.
@Schema()
abstract class $Kombin {
  List<String> get parcalar;
  String get gerekce;

  /// Gardıropta olmayan ama kombini tamamlayacak, katalogdan önerilen parça.
  String? get eksikParca;
}
