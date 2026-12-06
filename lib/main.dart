import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'pages/splash.dart';
import 'state.dart';
import 'l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  final st = AppState();
  await st.load();
  runApp(BelloraApp(st));
}

ThemeData _theme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0B6B3A), brightness: b);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: b == Brightness.dark ? const Color(0xFF0E1511) : const Color(0xFFF4FAF6),
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, foregroundColor: scheme.onSurface, centerTitle: false),
  );
}

class BelloraApp extends StatelessWidget {
  final AppState st;
  const BelloraApp(this.st, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final d = st.data;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Class Bell',
          locale: Locale(d.languageCode),
          supportedLocales: S.supported.keys.map((code) => Locale(code)).toList(),

          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: d.theme == 1 ? ThemeMode.light : (d.theme == 2 ? ThemeMode.dark : ThemeMode.system),
          home: SplashGate(st),
        );
      },
    );
  }
}
