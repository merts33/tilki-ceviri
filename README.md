# Tilki Çeviri

Flutter ile geliştirilmiş; belge yükleme, metin parçalama ve canlı okuma/çeviri deneyimi sunan çoklu platform (Android, Web, Masaüstü) uygulaması.

## Teknolojiler ve Paketler

- **Framework:** Flutter (Dart, Material 3, Açık/Koyu Tema)
- **Ağ & Çeviri:** `http`
- **Dosya & Depolama:** `file_picker`, `path_provider`, `shared_preferences`

## Proje Yapısı

- `lib/screens/belge_yukle_ekrani.dart` — Belge seçme ve yükleme ekranı
- `lib/screens/canli_okuyucu_ekrani.dart` — Parçalı canlı çeviri ve okuma ekranı
- `lib/services/translation_service.dart` — Çeviri API iletişim katmanı
- `lib/services/file_helper.dart` — Dosya okuma ve işleme yardımcıları
- `lib/models/translation_chunk.dart` — Çeviri parçası veri modeli
- `lib/widgets/tilki_maskot.dart` — Uygulama maskotu bileşeni

## Çalıştırma

```bash
flutter pub get
flutter run
```
