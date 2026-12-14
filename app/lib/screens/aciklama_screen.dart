import 'package:flutter/material.dart';

import '../hybrid/hybrid_router.dart';

/// Demo 3: Hybrid inference. Aynı istek cihazda ya da bulutta çalışır;
/// ekranda hangisinin yanıtladığı ve süresi görünür.
class AciklamaScreen extends StatefulWidget {
  const AciklamaScreen({super.key, required this.router});

  final HybridRouter router;

  @override
  State<AciklamaScreen> createState() => _AciklamaScreenState();
}

class _AciklamaScreenState extends State<AciklamaScreen> {
  // Cihazdaki model yalnızca İngilizce ve Korece için doğrulanmış; demoda
  // Türkçe ve İngilizce sonucu karşılaştırmak için metni değiştir.
  final _not = TextEditingController(
    text: 'Emerald green satin midi dress, beige heels, gold necklace',
  );
  HybridMode _mode = HybridMode.preferOnDevice;
  String _durum = '…';
  HybridResult? _sonuc;
  String? _hata;
  bool _calisiyor = false;

  @override
  void initState() {
    super.initState();
    _durumuYenile();
  }

  @override
  void dispose() {
    _not.dispose();
    super.dispose();
  }

  Future<void> _durumuYenile() async {
    final durum = await widget.router.onDevice.status();
    if (mounted) setState(() => _durum = durum);
  }

  Future<void> _indir() async {
    setState(() => _durum = 'DOWNLOADING');
    try {
      await widget.router.onDevice.download();
    } catch (e) {
      if (mounted) setState(() => _hata = '$e');
    }
    await _durumuYenile();
  }

  Future<void> _uret() async {
    setState(() {
      _calisiyor = true;
      _hata = null;
      _sonuc = null;
    });
    try {
      final sonuc = await widget.router.run(
        'Write one short, friendly social media caption (max 20 words) for '
        'this outfit: ${_not.text.trim()}',
        mode: _mode,
      );
      if (mounted) setState(() => _sonuc = sonuc);
    } catch (e) {
      if (mounted) setState(() => _hata = '$e');
    } finally {
      if (mounted) setState(() => _calisiyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sonuc = _sonuc;
    final cihazda = sonuc?.source == InferenceSource.onDevice;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.memory),
            title: Text('Cihazdaki model: $_durum'),
            trailing: _durum == 'DOWNLOADABLE'
                ? TextButton(onPressed: _indir, child: const Text('İndir'))
                : IconButton(
                    onPressed: _durumuYenile,
                    icon: const Icon(Icons.refresh),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _not,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Kombin notu',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<HybridMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: HybridMode.preferOnDevice,
              label: Text('Önce cihaz'),
            ),
            ButtonSegment(
              value: HybridMode.onlyOnDevice,
              label: Text('Yalnız cihaz'),
            ),
            ButtonSegment(
              value: HybridMode.preferInCloud,
              label: Text('Önce bulut'),
            ),
            ButtonSegment(
              value: HybridMode.onlyInCloud,
              label: Text('Yalnız bulut'),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _calisiyor ? null : _uret,
          icon: const Icon(Icons.bolt),
          label: const Text('Açıklama üret'),
        ),
        if (_calisiyor) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_hata != null) ...[
          const SizedBox(height: 12),
          Text(_hata!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        if (sonuc != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Chip(
                avatar: Icon(
                  cihazda ? Icons.smartphone : Icons.cloud_outlined,
                  size: 18,
                ),
                label: Text(cihazda ? 'Cihazda çalıştı' : 'Bulutta çalıştı'),
              ),
              const SizedBox(width: 8),
              Text('${sonuc.elapsed.inMilliseconds} ms'),
            ],
          ),
          const SizedBox(height: 8),
          Text(sonuc.text, style: theme.textTheme.bodyLarge),
        ],
      ],
    );
  }
}
