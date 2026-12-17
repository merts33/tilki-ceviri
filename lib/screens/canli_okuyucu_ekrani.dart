import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/translation_chunk.dart';
import '../services/file_helper.dart';
import '../services/translation_service.dart';
import '../widgets/tilki_maskot.dart';

class CanliOkuyucuEkrani extends StatefulWidget {
  final String? initialText;
  final String sourceLang;
  final String targetLang;
  final void Function(String from, String to)? onLanguageChanged;

  const CanliOkuyucuEkrani({
    super.key,
    this.initialText,
    required this.sourceLang,
    required this.targetLang,
    this.onLanguageChanged,
  });

  @override
  State<CanliOkuyucuEkrani> createState() => _CanliOkuyucuEkraniState();
}

class _CanliOkuyucuEkraniState extends State<CanliOkuyucuEkrani> {
  static const String _ornekMetin = '''
Welcome to Tilki Çeviri! Scroll down this document with your finger or mouse to see live incremental translation in action.

As you scroll further down, only the newly visible paragraphs are translated automatically. Paragraphs that have already been translated remain locked in memory and are never re-translated when you scroll back up or down.

This transparent overlay lets you adjust the opacity at the top so you can comfortably read the translated text while keeping the original document visible underneath.

Artificial intelligence and modern mobile frameworks allow developers to build responsive, cross-platform experiences that work seamlessly on both Android phones and desktop computers.

Whenever you want to translate a longer article, book chapter, or subtitle file, you can either open it directly here or switch to the Upload & Download tab to convert the entire document and save the translated file to your device.

Fast caching ensures zero stutter while scrolling. Even if a document contains hundreds of paragraphs, the app only processes what you are currently reading plus a small lookahead buffer.

Thank you for trying Tilki Çeviri. Happy reading and translating!
''';

  final ScrollController _scrollController = ScrollController();
  List<TranslationChunk> _chunks = [];
  final Map<int, GlobalKey> _itemKeys = {};

  double _opacity = 0.72;
  bool _showOriginal = true;
  double _mascotTop = 140;
  int _activeTranslations = 0;
  Timer? _scrollDebounce;

  @override
  void initState() {
    super.initState();
    _loadDocument(widget.initialText ?? _ornekMetin);
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant CanliOkuyucuEkrani oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialText != null &&
        widget.initialText != oldWidget.initialText) {
      _loadDocument(widget.initialText!);
    } else if (widget.sourceLang != oldWidget.sourceLang ||
        widget.targetLang != oldWidget.targetLang) {
      _resetForLanguageChange();
    }
  }

  @override
  void dispose() {
    _scrollDebounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _loadDocument(String text) {
    final parts = TranslationService.instance.splitIntoChunks(text);
    _itemKeys.clear();
    _chunks = List.generate(parts.length, (i) {
      _itemKeys[i] = GlobalKey();
      final cached = TranslationService.instance.getCached(
        parts[i],
        from: widget.sourceLang,
        to: widget.targetLang,
      );
      return TranslationChunk(
        index: i,
        originalText: parts[i],
        translatedText: cached,
        status: cached != null
            ? ChunkStatus.translated
            : ChunkStatus.untranslated,
      );
    });

    if (mounted) {
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _translateVisibleChunks();
      });
    }
  }

  void _resetForLanguageChange() {
    for (final chunk in _chunks) {
      final cached = TranslationService.instance.getCached(
        chunk.originalText,
        from: widget.sourceLang,
        to: widget.targetLang,
      );
      chunk.translatedText = cached;
      chunk.status = cached != null
          ? ChunkStatus.translated
          : ChunkStatus.untranslated;
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _translateVisibleChunks();
    });
  }

  void _onScroll() {
    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 60), () {
      _translateVisibleChunks();
    });
  }

  void _translateVisibleChunks() {
    if (!mounted || _chunks.isEmpty) return;

    final viewportHeight = MediaQuery.of(context).size.height;
    final indicesToTranslate = <int>[];

    for (var i = 0; i < _chunks.length; i++) {
      final chunk = _chunks[i];
      if (chunk.isTranslated || chunk.status == ChunkStatus.translating) {
        continue;
      }

      final keyContext = _itemKeys[i]?.currentContext;
      if (keyContext != null) {
        final box = keyContext.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          final pos = box.localToGlobal(Offset.zero);
          final top = pos.dy;
          final bottom = top + box.size.height;
          if (bottom >= -150 && top <= viewportHeight + 350) {
            indicesToTranslate.add(i);
          }
        }
      } else if (i < 4 && !_scrollController.hasClients) {
        indicesToTranslate.add(i);
      }
    }

    if (indicesToTranslate.isEmpty) return;

    for (final index in indicesToTranslate.take(4)) {
      _translateSingleChunk(index);
    }
  }

  Future<void> _translateSingleChunk(int index) async {
    if (index < 0 || index >= _chunks.length) return;
    final chunk = _chunks[index];
    if (chunk.isTranslated || chunk.status == ChunkStatus.translating) {
      return;
    }

    final from = widget.sourceLang;
    final to = widget.targetLang;

    setState(() {
      chunk.status = ChunkStatus.translating;
      _activeTranslations++;
    });

    try {
      final result = await TranslationService.instance.translateText(
        chunk.originalText,
        from: from,
        to: to,
      );
      if (!mounted) return;
      if (from != widget.sourceLang || to != widget.targetLang) return;

      setState(() {
        chunk.translatedText = result;
        chunk.status = ChunkStatus.translated;
        _activeTranslations = (_activeTranslations - 1).clamp(0, 999);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        chunk.status = ChunkStatus.error;
        _activeTranslations = (_activeTranslations - 1).clamp(0, 999);
      });
    }
  }

  Future<void> _pickFile() async {
    final picked = await FileHelper.pickTextFile();
    if (picked == null || picked.content.trim().isEmpty) return;

    _loadDocument(picked.content);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _showPasteDialog() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Metin Yapıştır'),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Çevirmek istediğiniz metni buraya yapıştırın...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Yükle'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (text != null && text.trim().isNotEmpty) {
      _loadDocument(text);
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    }
  }

  Future<void> _saveCurrentTranslated() async {
    final translatedBuffer = StringBuffer();
    for (final c in _chunks) {
      if (c.isTranslated) {
        translatedBuffer.writeln(c.translatedText);
        translatedBuffer.writeln();
      }
    }

    final output = translatedBuffer.toString().trim();
    if (output.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Henüz çevrilmiş bölüm yok.')),
      );
      return;
    }

    try {
      final savePath = await FileHelper.saveTextFile(
        content: output,
        fileName: 'ceviri_tilki.txt',
        dialogTitle: 'Çevrilmiş Metni Kaydet',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydedildi: $savePath')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydetme hatası: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final translatedCount = _chunks.where((c) => c.isTranslated).length;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.surface.withValues(alpha: 0.4),
                theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        Column(
          children: [
            _buildTopControls(theme, translatedCount),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(14, 8, 82, 24),
                itemCount: _chunks.length,
                itemBuilder: (context, index) {
                  final chunk = _chunks[index];
                  return Container(
                    key: _itemKeys[index],
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface.withValues(
                              alpha: _opacity,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: chunk.isTranslated
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: 0.45,
                                    )
                                  : theme.colorScheme.outlineVariant.withValues(
                                      alpha: 0.5,
                                    ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    chunk.isTranslated
                                        ? Icons.check_circle_rounded
                                        : chunk.status == ChunkStatus.translating
                                            ? Icons.sync_rounded
                                            : chunk.status == ChunkStatus.error
                                                ? Icons.error_outline_rounded
                                                : Icons.schedule_rounded,
                                    size: 16,
                                    color: chunk.isTranslated
                                        ? Colors.green
                                        : chunk.status == ChunkStatus.error
                                            ? theme.colorScheme.error
                                            : theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    chunk.isTranslated
                                        ? 'Çevrildi (Kilitli)'
                                        : chunk.status == ChunkStatus.translating
                                            ? 'Çevriliyor...'
                                            : chunk.status == ChunkStatus.error
                                                ? 'Hata - Dokunarak Dene'
                                                : 'Bekliyor',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (chunk.status == ChunkStatus.error)
                                    TextButton(
                                      onPressed: () {
                                        chunk.status = ChunkStatus.untranslated;
                                        _translateSingleChunk(index);
                                      },
                                      child: const Text('Tekrar Dene'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (chunk.isTranslated)
                                SelectableText(
                                  chunk.translatedText!,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    height: 1.45,
                                    fontWeight: FontWeight.w500,
                                  ),
                                )
                              else if (chunk.status == ChunkStatus.translating)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: LinearProgressIndicator(minHeight: 3),
                                ),
                              if (_showOriginal) ...[
                                if (chunk.isTranslated)
                                  const Divider(height: 16),
                                SelectableText(
                                  chunk.originalText,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        Positioned(
          right: 12,
          top: _mascotTop,
          child: GestureDetector(
            onVerticalDragUpdate: (details) {
              setState(() {
                _mascotTop = (_mascotTop + details.delta.dy).clamp(
                  80.0,
                  MediaQuery.of(context).size.height - 180,
                );
              });
            },
            child: TilkiMaskot(
              ceviriyorMu: _activeTranslations > 0,
              onTap: _translateVisibleChunks,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopControls(ThemeData theme, int translatedCount) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.85),
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _buildLangDropdown(
                      value: widget.sourceLang,
                      items: TranslationService.sourceLanguages,
                      onChanged: (val) {
                        if (val != null) {
                          widget.onLanguageChanged?.call(val, widget.targetLang);
                        }
                      },
                    ),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                    _buildLangDropdown(
                      value: widget.targetLang,
                      items: TranslationService.targetLanguages,
                      onChanged: (val) {
                        if (val != null) {
                          widget.onLanguageChanged?.call(widget.sourceLang, val);
                        }
                      },
                    ),
                    Chip(
                      label: Text('$translatedCount / ${_chunks.length}'),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.content_paste_rounded),
                tooltip: 'Metin Yapıştır',
                onPressed: _showPasteDialog,
              ),
              IconButton(
                icon: const Icon(Icons.file_open_rounded),
                tooltip: 'Belge Seç (.txt, .md)',
                onPressed: _pickFile,
              ),
              IconButton(
                icon: const Icon(Icons.download_rounded),
                tooltip: 'Çevrileni İndir',
                onPressed: _saveCurrentTranslated,
              ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.opacity_rounded, size: 18),
              const SizedBox(width: 6),
              const Text('Şeffaflık'),
              Expanded(
                child: Slider(
                  value: _opacity,
                  min: 0.2,
                  max: 0.98,
                  onChanged: (v) => setState(() => _opacity = v),
                ),
              ),
              FilterChip(
                label: const Text('Orijinal'),
                selected: _showOriginal,
                onSelected: (v) => setState(() => _showOriginal = v),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLangDropdown({
    required String value,
    required List<LanguageOption> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: value,
        isDense: true,
        items: items
            .map(
              (l) => DropdownMenuItem(
                value: l.code,
                child: Text(l.name, style: const TextStyle(fontSize: 13)),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}
