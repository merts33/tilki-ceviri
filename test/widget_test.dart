import 'package:flutter_test/flutter_test.dart';
import 'package:tilki_ceviri/main.dart';
import 'package:tilki_ceviri/services/translation_service.dart';

void main() {
  testWidgets('TilkiCeviriApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TilkiCeviriApp());
    expect(find.text('Tilki Çeviri'), findsOneWidget);
    expect(find.text('Şeffaf Çeviri'), findsOneWidget);
  });

  test('TranslationService splits paragraphs cleanly', () {
    final chunks = TranslationService.instance.splitIntoChunks(
      'First paragraph.\n\nSecond paragraph.\n\nThird paragraph.',
    );
    expect(chunks.length, 3);
    expect(chunks[0], 'First paragraph.');
    expect(chunks[1], 'Second paragraph.');
    expect(chunks[2], 'Third paragraph.');
  });
}
