import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kombin_shared/kombin_shared.dart';

import '../ai/kiyafet_etiketleyici.dart';
import '../gardirop.dart';

/// Demo 1: Firebase AI Logic. Fotoğraf seç, tipli etiket ve akan tarif al.
class EtiketScreen extends StatefulWidget {
  const EtiketScreen({
    super.key,
    required this.etiketleyici,
    required this.gardirop,
  });

  final KiyafetEtiketleyici etiketleyici;
  final Gardirop gardirop;

  @override
  State<EtiketScreen> createState() => _EtiketScreenState();
}

class _EtiketScreenState extends State<EtiketScreen> {
  Uint8List? _bytes;
  Kiyafet? _kiyafet;
  String _tarif = '';
  String? _hata;
  bool _calisiyor = false;
  Duration? _ilkParca;
  Duration? _etiketSuresi;

  Future<void> _sec(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final mime = file.mimeType ?? 'image/jpeg';

    setState(() {
      _bytes = bytes;
      _kiyafet = null;
      _tarif = '';
      _hata = null;
      _ilkParca = null;
      _etiketSuresi = null;
      _calisiyor = true;
    });

    final sw = Stopwatch()..start();
    try {
      // İki çağrı paralel: biri tipli JSON, diğeri akan metin.
      final etiket = widget.etiketleyici.etiketle(bytes, mime).then((k) {
        if (!mounted) return;
        setState(() {
          _kiyafet = k;
          _etiketSuresi = sw.elapsed;
        });
        widget.gardirop.ekle(k);
      });
      final tarif = () async {
        await for (final parca in widget.etiketleyici.tarifEt(bytes, mime)) {
          if (!mounted) return;
          setState(() {
            _ilkParca ??= sw.elapsed;
            _tarif += parca;
          });
        }
      }();
      await Future.wait([etiket, tarif]);
    } catch (e) {
      if (mounted) setState(() => _hata = '$e');
    } finally {
      if (mounted) setState(() => _calisiyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final k = _kiyafet;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _calisiyor ? null : () => _sec(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeriden seç'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _calisiyor ? null : () => _sec(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Fotoğraf çek'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_bytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(_bytes!, height: 260, fit: BoxFit.cover),
          ),
        if (_calisiyor) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_hata != null) ...[
          const SizedBox(height: 12),
          Text(_hata!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        if (k != null) ...[
          const SizedBox(height: 16),
          Text('Structured output', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text('tür: ${k.tur}')),
              Chip(label: Text('renk: ${k.renk}')),
              for (final e in k.etiketler) Chip(label: Text(e)),
            ],
          ),
          Text(
            '${k.aciklama} · ${_etiketSuresi?.inMilliseconds ?? 0} ms · '
            'gardıroba eklendi',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (_tarif.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Akan yanıt · ilk parça ${_ilkParca?.inMilliseconds ?? 0} ms',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Text(_tarif, style: theme.textTheme.bodyLarge),
        ],
      ],
    );
  }
}
