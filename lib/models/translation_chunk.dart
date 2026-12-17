enum ChunkStatus {
  untranslated,
  translating,
  translated,
  error,
}

class TranslationChunk {
  final int index;
  final String originalText;
  String? translatedText;
  ChunkStatus status;

  TranslationChunk({
    required this.index,
    required this.originalText,
    this.translatedText,
    this.status = ChunkStatus.untranslated,
  });

  bool get isTranslated => status == ChunkStatus.translated && translatedText != null;
}
