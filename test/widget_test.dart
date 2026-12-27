import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaya/engine/knowledge_base.dart';
import 'package:kaya/l10n/kaya_l10n.dart';
import 'package:kaya/main.dart';
import 'package:kaya/state/history_store.dart';
import 'package:kaya/widgets/kaya_helpers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/theme.dart';

void main() {
  setUpAll(() {
    UiTypography.useGoogleFonts = false;
  });

  Future<KayaServices> makeServices() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final raw = File('assets/data/knowledge_base.json').readAsStringSync();
    final kb = KnowledgeBase.fromJsonString(raw);
    return KayaServices(
      kb: kb,
      locale: LocaleController(prefs),
      history: HistoryStore(prefs),
    );
  }

  Future<void> pumpRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('Full body -> zoom -> decision tree -> result -> bilingual toggle', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final services = await makeServices();
    await tester.pumpWidget(KayaApp(services: services));
    await pumpRoute(tester);

    // Starts in English with Kaya title and body controls
    expect(find.text('Triage'), findsOneWidget);
    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    // Toggle to Hindi right from the app bar
    await tester.tap(find.text('हिं'));
    await pumpRoute(tester);
    expect(find.text('काया'), findsOneWidget);
    expect(find.text('आगे'), findsOneWidget);

    // Toggle back to English and tap Head & Face chip to zoom in
    await tester.tap(find.text('EN'));
    await pumpRoute(tester);

    await tester.tap(find.text('Head & Face'));
    await pumpRoute(tester);

    // Zoomed view shows sub-parts both on the anatomy pin and in the picker list
    expect(find.text('Nose & Sinuses'), findsAtLeastNWidgets(1));
    expect(find.text('Full Body'), findsOneWidget);

    // Scroll to and tap Nose & Sinuses sub-part card to enter the visual decision tree
    final sinusCard = find.text('Nose & Sinuses').last;
    await tester.ensureVisible(sinusCard);
    await tester.pump();
    await tester.tap(sinusCard);
    await pumpRoute(tester);

    // Answer decision tree question -> Context step -> Result screen
    expect(find.text('Which nasal or sinus symptom stands out most?'), findsOneWidget);
    await tester.tap(find.text('Heavy cheek/forehead pressure worse bending forward'));
    await pumpRoute(tester);

    expect(find.text('How strong & how long?'), findsOneWidget);
    await tester.tap(find.text('View Suggested Issue'));
    await pumpRoute(tester);

    // Reaches Result screen with medicines, homemade remedies, and saves to History
    expect(find.text('Sinus Congestion / Sinusitis'), findsOneWidget);
    expect(find.text('Commonly Used Medicines'), findsOneWidget);
    expect(find.text('Homemade Remedies'), findsOneWidget);
    expect(services.history.items.length, 1);

    // Navigate back home and open Settings
    await tester.tap(find.text('Start New Check'));
    await pumpRoute(tester);

    await tester.tap(find.byTooltip('Settings'));
    await pumpRoute(tester);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
  });
}
