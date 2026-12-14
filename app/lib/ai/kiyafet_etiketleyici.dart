import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:kombin_shared/kombin_shared.dart';

import 'model_provider.dart';

/// Firebase AI Logic ile fotoğraftan kıyafet bilgisi çıkarır.
class KiyafetEtiketleyici {
  KiyafetEtiketleyici(this._models);

  final ModelProvider _models;

  /// Modelin döndüreceği JSON'un şekli. Alanlar varsayılan olarak zorunludur.
  static final _schema = Schema.object(
    properties: {
      'tur': Schema.enumString(
        enumValues: [
          'ust',
          'alt',
          'elbise',
          'dis_giyim',
          'ayakkabi',
          'aksesuar',
        ],
      ),
      'renk': Schema.string(),
      'etiketler': Schema.array(items: Schema.string()),
      'aciklama': Schema.string(),
    },
  );

  /// Structured output: serbest metin yerine [Kiyafet] döner.
  Future<Kiyafet> etiketle(Uint8List bytes, String mimeType) async {
    final model = _models.model(
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: _schema,
      ),
    );
    final res = await model.generateContent([
      Content.multi([
        TextPart(
          'Fotoğraftaki ana kıyafeti sınıflandır. "renk" tek bir Türkçe renk '
          'adı, "etiketler" en fazla beş kısa Türkçe etiket, "aciklama" '
          'rengi içermeyen en fazla beş kelimelik Türkçe bir tarif olsun.',
        ),
        InlineDataPart(mimeType, bytes),
      ]),
    ]);
    final text = res.text;
    if (text == null || text.isEmpty) {
      throw StateError('Model boş yanıt döndürdü.');
    }
    // Şema modeli yönlendirir; son doğrulama yine istemcide.
    return Kiyafet.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  /// Akan yanıt: ilk kelime, yanıtın tamamı beklenmeden ekrana gelir.
  Stream<String> tarifEt(Uint8List bytes, String mimeType) {
    final model = _models.model(
      systemInstruction: Content.system(
        'Sen bir stil asistanısın. Kısa, sıcak ve Türkçe yaz.',
      ),
    );
    return model
        .generateContentStream([
          Content.multi([
            TextPart('Bu kıyafeti iki cümleyle tarif et ve neyle giyileceğini öner.'),
            InlineDataPart(mimeType, bytes),
          ]),
        ])
        .map((chunk) => chunk.text ?? '');
  }
}
