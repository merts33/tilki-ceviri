import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LanguageOption {
  final String code;
  final String name;

  const LanguageOption(this.code, this.name);
}

class TranslationService {
  TranslationService._();

  static final TranslationService instance = TranslationService._();

  static const List<LanguageOption> sourceLanguages = [
    LanguageOption('auto', 'Otomatik Algıla'),
    LanguageOption('en', 'İngilizce'),
    LanguageOption('tr', 'Türkçe'),
    LanguageOption('de', 'Almanca'),
    LanguageOption('fr', 'Fransızca'),
    LanguageOption('es', 'İspanyolca'),
    LanguageOption('ru', 'Rusça'),
    LanguageOption('ar', 'Arapça'),
    LanguageOption('ja', 'Japonca'),
    LanguageOption('ko', 'Korece'),
  ];

  static const List<LanguageOption> targetLanguages = [
    LanguageOption('tr', 'Türkçe'),
    LanguageOption('en', 'İngilizce'),
    LanguageOption('de', 'Almanca'),
    LanguageOption('fr', 'Fransızca'),
    LanguageOption('es', 'İspanyolca'),
    LanguageOption('ru', 'Rusça'),
    LanguageOption('ar', 'Arapça'),
    LanguageOption('ja', 'Japonca'),
    LanguageOption('ko', 'Korece'),
  ];

  final http.Client _client = http.Client();
  final Map<String, String> _cache = {};
  final Map<String, Future<String>> _inFlight = {};

  String _cacheKey(String text, String from, String to) =>
      '$from|$to|${text.trim()}';

  String? getCached(String text, {required String from, required String to}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    return _cache[_cacheKey(trimmed, from, to)];
  }

  List<String> splitIntoChunks(String text) {
    final normalized = text.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return [];

    final rawParagraphs = normalized.split(RegExp(r'\n\s*\n'));
    final chunks = <String>[];

    for (final p in rawParagraphs) {
      final trimmed = p.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.length <= 600) {
        chunks.add(trimmed);
      } else {
        final lines = trimmed.split('\n');
        var buffer = StringBuffer();
        for (final line in lines) {
          if (buffer.length + line.length > 550 && buffer.isNotEmpty) {
            chunks.add(buffer.toString().trim());
            buffer = StringBuffer();
          }
          if (buffer.isNotEmpty) buffer.write('\n');
          buffer.write(line);
        }
        if (buffer.isNotEmpty) {
          chunks.add(buffer.toString().trim());
        }
      }
    }
    return chunks;
  }

  Future<String> translateText(
    String text, {
    required String from,
    required String to,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return Future.value('');
    if (from == to && from != 'auto') return Future.value(trimmed);

    final key = _cacheKey(trimmed, from, to);
    final cached = _cache[key];
    if (cached != null) return Future.value(cached);

    final existing = _inFlight[key];
    if (existing != null) return existing;

    final future = _performTranslation(trimmed, from: from, to: to).then((res) {
      _cache[key] = res;
      _inFlight.remove(key);
      return res;
    }).catchError((Object e) {
      _inFlight.remove(key);
      throw e;
    });

    _inFlight[key] = future;
    return future;
  }

  Future<String> _performTranslation(
    String text, {
    required String from,
    required String to,
  }) async {
    try {
      final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
        'client': 'gtx',
        'sl': from,
        'tl': to,
        'dt': 't',
        'q': text,
      });

      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List && decoded.isNotEmpty && decoded[0] is List) {
          final buffer = StringBuffer();
          for (final item in decoded[0] as List) {
            if (item is List && item.isNotEmpty && item[0] is String) {
              buffer.write(item[0]);
            }
          }
          final result = buffer.toString().trim();
          if (result.isNotEmpty) return result;
        }
      }
    } catch (_) {
      // Fall through to secondary provider.
    }

    final fallbackLang = from == 'auto' ? 'en' : from;
    final myMemoryUri = Uri.https('api.mymemory.translated.net', '/get', {
      'q': text,
      'langpair': '$fallbackLang|$to',
    });

    final fallbackResp = await _client
        .get(myMemoryUri)
        .timeout(const Duration(seconds: 10));

    if (fallbackResp.statusCode == 200) {
      final json = jsonDecode(fallbackResp.body) as Map<String, dynamic>;
      final data = json['responseData'] as Map<String, dynamic>?;
      final translated = data?['translatedText'] as String?;
      if (translated != null && translated.trim().isNotEmpty) {
        return translated.trim();
      }
    }

    throw Exception('Çeviri servisine ulaşılamadı.');
  }

  void clearCache() {
    _cache.clear();
  }
}
