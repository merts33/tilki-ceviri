import 'package:flutter/material.dart';
import 'screens/belge_yukle_ekrani.dart';
import 'screens/canli_okuyucu_ekrani.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TilkiCeviriApp());
}

class TilkiCeviriApp extends StatefulWidget {
  const TilkiCeviriApp({super.key});

  @override
  State<TilkiCeviriApp> createState() => _TilkiCeviriAppState();
}

class _TilkiCeviriAppState extends State<TilkiCeviriApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  Widget build(BuildContext context) {
    const foxOrange = Color(0xFFEA580C);

    return MaterialApp(
      title: 'Tilki Çeviri',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: foxOrange,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: foxOrange,
          brightness: Brightness.dark,
        ),
      ),
      home: AnaEkran(
        isDark: _themeMode == ThemeMode.dark,
        onToggleTheme: () {
          setState(() {
            _themeMode = _themeMode == ThemeMode.dark
                ? ThemeMode.light
                : ThemeMode.dark;
          });
        },
      ),
    );
  }
}

class AnaEkran extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;

  const AnaEkran({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
  });

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  int _selectedIndex = 0;
  String _sourceLang = 'auto';
  String _targetLang = 'tr';
  String? _readerText;

  void _updateLanguages(String from, String to) {
    setState(() {
      _sourceLang = from;
      _targetLang = to;
    });
  }

  void _openInReader(String text) {
    setState(() {
      _readerText = text;
      _selectedIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 720;

    final pages = [
      CanliOkuyucuEkrani(
        initialText: _readerText,
        sourceLang: _sourceLang,
        targetLang: _targetLang,
        onLanguageChanged: _updateLanguages,
      ),
      BelgeYukleEkrani(
        sourceLang: _sourceLang,
        targetLang: _targetLang,
        onLanguageChanged: _updateLanguages,
        onOpenInReader: _openInReader,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/tilki.jpg',
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
            const Text('Tilki Çeviri'),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              widget.isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            tooltip: widget.isDark ? 'Açık Tema' : 'Koyu Tema',
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.layers_rounded),
                      label: Text('Şeffaf Çeviri'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.upload_file_rounded),
                      label: Text('Belge Yükle'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: IndexedStack(index: _selectedIndex, children: pages)),
              ],
            )
          : IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.layers_rounded),
                  label: 'Şeffaf Çeviri',
                ),
                NavigationDestination(
                  icon: Icon(Icons.upload_file_rounded),
                  label: 'Belge Yükle & İndir',
                ),
              ],
            ),
    );
  }
}
