import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/file_helper.dart';
import '../services/translation_service.dart';
import '../widgets/tilki_maskot.dart';

class BelgeYukleEkrani extends StatefulWidget {
  final String sourceLang;
  final String targetLang;
  final void Function(String from, String to)? onLanguageChanged;
  final ValueChanged<String>? onOpenInReader;

  const BelgeYukleEkrani({
    super.key,
    required this.sourceLang,
    required this.targetLang,
    this.onLanguageChanged,
    this.onOpenInReader,
  });

  @override
  State<BelgeYukleEkrani> createState() => _BelgeYukleEkraniState();
}

class _BelgeYukleEkraniState extends State<BelgeYukleEkrani> {
  final TextEditingController _inputController = TextEditingController();
  String _translatedOutput = '';
  String? _loadedFileName;
  bool _isTranslating = false;
  int _completedChunks = 0;
  int _totalChunks = 0;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final picked = await FileHelper.pickTextFile();
    if (picked == null) return;

    setState(() {
      _loadedFileName = picked.name;
      _inputController.text = picked.content;
      _translatedOutput = '';
    });
  }

  Future<void> _translateAll() async {
    final raw = _inputController.text.trim();
    if (raw.isEmpty || _isTranslating) return;

    final chunks = TranslationService.instance.splitIntoChunks(raw);
    if (chunks.isEmpty) return;

    setState(() {
      _isTranslating = true;
      _completedChunks = 0;
      _totalChunks = chunks.length;
      _translatedOutput = '';
    });

    final results = List<String>.filled(chunks.length, '');
    const concurrency = 4;

    for (var start = 0; start < chunks.length; start += concurrency) {
      final end = (start + concurrency).clamp(0, chunks.length);
      final futures = <Future<void>>[];

      for (var i = start; i < end; i++) {
        futures.add(() async {
          try {
            results[i] = await TranslationService.instance.translateText(
              chunks[i],
              from: widget.sourceLang,
              to: widget.targetLang,
            );
          } catch (_) {
            results[i] = chunks[i];
          }
          if (mounted) {
            setState(() {
              _completedChunks++;
              _translatedOutput = results
                  .where((r) => r.isNotEmpty)
                  .join('\n\n');
            });
          }
        }());
      }

      await Future.wait(futures);
    }

    if (!mounted) return;
    setState(() {
      _isTranslating = false;
      _translatedOutput = results.join('\n\n');
    });
  }

  Future<void> _downloadResult() async {
    final text = _translatedOutput.trim();
    if (text.isEmpty) return;

    final baseName = _loadedFileName != null
        ? _loadedFileName!.replaceAll(RegExp(r'\.[^.]+$'), '')
        : 'tilki_ceviri';
    final fileName = '${baseName}_ceviri.txt';

    try {
      final savePath = await FileHelper.saveTextFile(
        content: text,
        fileName: fileName,
        dialogTitle: 'Çevrilmiş Belgeyi İndir',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('İndirildi: $savePath')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('İndirme hatası: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = _totalChunks > 0 ? _completedChunks / _totalChunks : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TilkiMaskot(
                ceviriyorMu: _isTranslating,
                size: 48,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Belge veya Metin Çevirici',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _loadedFileName != null
                          ? 'Yüklü dosya: $_loadedFileName'
                          : 'Metni yapıştırın veya .txt / .md dosyası yükleyin',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: widget.sourceLang,
                    underline: const SizedBox.shrink(),
                    items: TranslationService.sourceLanguages
                        .map((l) => DropdownMenuItem(
                              value: l.code,
                              child: Text(l.name),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        widget.onLanguageChanged?.call(v, widget.targetLang);
                      }
                    },
                  ),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                  DropdownButton<String>(
                    value: widget.targetLang,
                    underline: const SizedBox.shrink(),
                    items: TranslationService.targetLanguages
                        .map((l) => DropdownMenuItem(
                              value: l.code,
                              child: Text(l.name),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        widget.onLanguageChanged?.call(widget.sourceLang, v);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            maxLines: 7,
            decoration: const InputDecoration(
              labelText: 'Kaynak Metin',
              hintText: 'Çevirmek istediğiniz metni buraya yazın veya yapıştırın...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: _isTranslating ? null : _pickFile,
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Belge Yükle'),
              ),
              FilledButton.icon(
                onPressed: _isTranslating ? null : _translateAll,
                icon: const Icon(Icons.translate_rounded),
                label: Text(_isTranslating ? 'Çevriliyor...' : 'Tümünü Çevir'),
              ),
              OutlinedButton.icon(
                onPressed: _inputController.text.trim().isEmpty
                    ? null
                    : () => widget.onOpenInReader?.call(_inputController.text),
                icon: const Icon(Icons.visibility_rounded),
                label: const Text('Şeffaf Okuyucuda Aç'),
              ),
            ],
          ),
          if (_isTranslating || _totalChunks > 0) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(value: _isTranslating ? progress : 1.0),
            const SizedBox(height: 4),
            Text(
              _isTranslating
                  ? 'Çevriliyor: $_completedChunks / $_totalChunks parça'
                  : 'Tamamlandı: $_totalChunks parça çevrildi',
              style: theme.textTheme.labelSmall,
            ),
          ],
          if (_translatedOutput.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Çevrilmiş Metin',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.copy_rounded),
                  tooltip: 'Kopyala',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _translatedOutput));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Panoya kopyalandı.')),
                    );
                  },
                ),
                FilledButton.tonalIcon(
                  onPressed: _downloadResult,
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Çevrilmiş Hali İndir'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.45,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: SelectableText(
                _translatedOutput,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
