import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/theme.dart';

import 'engine/knowledge_base.dart';
import 'l10n/kaya_l10n.dart';
import 'screens/home_shell.dart';
import 'state/history_store.dart';
import 'widgets/kaya_helpers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final kb = await KnowledgeBase.loadAsset();
  final services = KayaServices(
    kb: kb,
    locale: LocaleController(prefs),
    history: HistoryStore(prefs),
  );
  runApp(KayaApp(services: services));
}

class KayaApp extends StatelessWidget {
  const KayaApp({super.key, required this.services});

  final KayaServices services;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: services.locale,
      builder: (context, _) {
        return UiApp(
          title: 'Triage',
          locale: services.locale.locale,
          supportedLocales: const [Locale('en'), Locale('hi')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: HomeShell(services: services),
        );
      },
    );
  }
}
