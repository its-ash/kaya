import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaya/engine/knowledge_base.dart';
import 'package:kaya/l10n/kaya_l10n.dart';
import 'package:kaya/main.dart';
import 'package:kaya/state/history_store.dart';
import 'package:kaya/widgets/body_3d_stage.dart';
import 'package:kaya/widgets/kaya_helpers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<KayaServices> makeServices() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final raw = File('assets/data/knowledge_base.json').readAsStringSync();
    final kb = KnowledgeBase.fromJsonString(raw);
    expect(kb.validate(), isEmpty);
    expect(kb.regions.length, 11);
    expect(kb.regions.fold<int>(0, (acc, r) => acc + r.subParts.length), greaterThanOrEqualTo(60));
    return KayaServices(
      kb: kb,
      locale: LocaleController(prefs),
      history: HistoryStore(prefs),
    );
  }

  Future<void> pumpRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('3D 360 rotation + X-Ray + 60 sub-parts + multi-step interview -> result', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.4;
    addTearDown(tester.view.reset);

    final services = await makeServices();
    await tester.pumpWidget(KayaApp(services: services));
    await pumpRoute(tester);

    expect(find.text('Kaya'), findsOneWidget);
    expect(find.byType(Body3DStage), findsOneWidget);
    expect(find.text('3D 0°'), findsOneWidget);

    // Drag horizontally on the 3D stage to rotate in 3D space
    await tester.drag(find.byType(Body3DStage), const Offset(140, 0));
    await pumpRoute(tester);
    expect(find.text('3D 0°'), findsNothing);

    // Toggle 3D X-Ray organ mode and snap to Back 180°
    await tester.tap(find.text('X-Ray'));
    await pumpRoute(tester);
    await tester.tap(find.text('Back'));
    await pumpRoute(tester);
    expect(find.text('3D 180°'), findsOneWidget);

    // Toggle to Hindi right from the app bar
    await tester.tap(find.text('हिं'));
    await pumpRoute(tester);
    expect(find.text('काया'), findsOneWidget);

    // Toggle back to English and select Head & Face region chip
    await tester.tap(find.text('EN'));
    await pumpRoute(tester);

    await tester.tap(find.textContaining('Head & Face'));
    await pumpRoute(tester);

    // Zoomed view shows expanded sub-parts count and granular list
    expect(find.text('8 areas'), findsOneWidget);
    expect(find.text('Full Body'), findsOneWidget);

    final sinusCard = find.text('Nose & Sinuses').last;
    await tester.ensureVisible(sinusCard);
    await tester.pump();
    await tester.tap(sinusCard);
    await pumpRoute(tester);

    // Question 1: Primary nasal/sinus symptom
    expect(find.text('Which nasal or sinus symptom stands out most?'), findsOneWidget);
    await tester.tap(find.text('Heavy cheek/forehead pressure worse bending forward'));
    await pumpRoute(tester);

    // Question 2: Follow-up clinical differentiation question
    expect(find.text('Which additional detail best describes what you notice?'), findsOneWidget);
    await tester.tap(find.textContaining('Matches closely:'));
    await pumpRoute(tester);

    // Step 3: Expanded 5-question Clinical Context Interview
    expect(find.text('How strong & how long?'), findsOneWidget);
    expect(find.text('How did it start?'), findsOneWidget);
    expect(find.text('How does it feel?'), findsOneWidget);
    await tester.ensureVisible(find.text('Sudden (minutes)'));
    await tester.pump();
    await tester.tap(find.text('Sudden (minutes)'));
    await tester.pump();
    await tester.ensureVisible(find.text('Fever or chills'));
    await tester.pump();
    await tester.tap(find.text('Fever or chills'));
    await tester.pump();

    await tester.tap(find.text('View Suggested Issue'));
    await pumpRoute(tester);

    // Reaches Result screen with context escalation (selfCare + Fever -> seeDoctor)
    expect(find.text('Sinus Congestion / Sinusitis'), findsOneWidget);
    expect(find.text('Commonly Used Medicines'), findsOneWidget);
    expect(find.text('Homemade Remedies'), findsOneWidget);
    expect(services.history.items.length, 1);
    expect(services.history.items.first.modifiers, isNotEmpty);

    await tester.tap(find.text('Start New Check'));
    await pumpRoute(tester);

    await tester.tap(find.byTooltip('Settings'));
    await pumpRoute(tester);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Developer'), findsNothing);
  });
}
