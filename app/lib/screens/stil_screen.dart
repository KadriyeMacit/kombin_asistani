import 'package:flutter/material.dart';
import 'package:kombin_shared/kombin_shared.dart';

import '../gardirop.dart';
import '../genkit/stil_service.dart';

/// Demo 2: Genkit. Sunucudaki flow, tool'ları kullanarak kombin önerir.
class StilScreen extends StatefulWidget {
  const StilScreen({super.key, required this.service, required this.gardirop});

  final StilService service;
  final Gardirop gardirop;

  @override
  State<StilScreen> createState() => _StilScreenState();
}

class _StilScreenState extends State<StilScreen> {
  final _etkinlik = TextEditingController(text: 'Yarın akşam düğün');
  final _sehir = TextEditingController(text: 'İstanbul');
  Kombin? _kombin;
  String? _hata;
  bool _calisiyor = false;
  Duration? _sure;

  @override
  void dispose() {
    _etkinlik.dispose();
    _sehir.dispose();
    super.dispose();
  }

  Future<void> _oner() async {
    setState(() {
      _calisiyor = true;
      _hata = null;
      _kombin = null;
    });
    final sw = Stopwatch()..start();
    try {
      final kombin = await widget.service.oner(
        StilIstegi(
          etkinlik: _etkinlik.text.trim(),
          sehir: _sehir.text.trim(),
          gardirop: widget.gardirop.tarifler,
        ),
      );
      if (mounted) {
        setState(() {
          _kombin = kombin;
          _sure = sw.elapsed;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _hata = '$e');
    } finally {
      if (mounted) setState(() => _calisiyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kombin = _kombin;
    return ListenableBuilder(
      listenable: widget.gardirop,
      builder: (context, _) {
        final parcalar = widget.gardirop.parcalar;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _etkinlik,
              decoration: const InputDecoration(
                labelText: 'Etkinlik',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sehir,
              decoration: const InputDecoration(
                labelText: 'Şehir',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Gardırop (${parcalar.length})',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                TextButton(
                  onPressed: widget.gardirop.ornekYukle,
                  child: const Text('Örnek gardırop yükle'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in parcalar)
                  Chip(label: Text('${p.renk} ${p.aciklama}')),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _calisiyor || parcalar.isEmpty ? null : _oner,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Kombin öner'),
            ),
            if (_calisiyor) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (_hata != null) ...[
              const SizedBox(height: 12),
              Text(_hata!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            if (kombin != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Önerilen kombin · ${_sure?.inMilliseconds ?? 0} ms',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      for (final p in kombin.parcalar)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.check_circle_outline),
                          title: Text(p),
                        ),
                      if (kombin.eksikParca != null &&
                          kombin.eksikParca!.isNotEmpty)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.shopping_bag_outlined),
                          title: Text(kombin.eksikParca!),
                          subtitle: const Text('Katalogdan önerildi'),
                        ),
                      const Divider(),
                      Text(kombin.gerekce),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
