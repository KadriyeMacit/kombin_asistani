import 'package:flutter/foundation.dart';
import 'package:kombin_shared/kombin_shared.dart';

/// Bellekte tutulan basit gardırop. Demo için yeterli; kalıcı değil.
class Gardirop extends ChangeNotifier {
  final List<Kiyafet> _parcalar = [];

  List<Kiyafet> get parcalar => List.unmodifiable(_parcalar);

  /// Genkit flow'una gönderilen kısa tarifler.
  List<String> get tarifler =>
      _parcalar.map((k) => '${k.renk} ${k.aciklama}').toList();

  void ekle(Kiyafet kiyafet) {
    _parcalar.add(kiyafet);
    notifyListeners();
  }

  /// Fotoğraf çekmeden Genkit demosuna geçebilmek için.
  void ornekYukle() {
    _parcalar
      ..clear()
      ..addAll([
        Kiyafet(
          tur: 'ust',
          renk: 'beyaz',
          etiketler: ['gömlek', 'klasik'],
          aciklama: 'saten gömlek',
        ),
        Kiyafet(
          tur: 'dis_giyim',
          renk: 'lacivert',
          etiketler: ['blazer', 'şık'],
          aciklama: 'blazer ceket',
        ),
        Kiyafet(
          tur: 'alt',
          renk: 'siyah',
          etiketler: ['pantolon', 'kumaş'],
          aciklama: 'yüksek bel kumaş pantolon',
        ),
        Kiyafet(
          tur: 'elbise',
          renk: 'zümrüt yeşili',
          etiketler: ['midi', 'davet'],
          aciklama: 'midi boy saten elbise',
        ),
        Kiyafet(
          tur: 'ayakkabi',
          renk: 'bej',
          etiketler: ['topuklu'],
          aciklama: 'topuklu ayakkabı',
        ),
      ]);
    notifyListeners();
  }
}
