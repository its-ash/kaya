import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kaya/engine/knowledge_base.dart';
import 'package:kaya/engine/models.dart';
import 'package:kaya/engine/triage_session.dart';
import 'package:kaya/l10n/kaya_l10n.dart';
import 'package:kaya/state/history_store.dart';

void main() {
  late KnowledgeBase kb;

  setUpAll(() {
    final raw = File('assets/data/knowledge_base.json').readAsStringSync();
    kb = KnowledgeBase.fromJsonString(raw);
  });

  group('KnowledgeBase integrity & bilingual completeness', () {
    test('passes full graph validation with zero errors', () {
      expect(kb.validate(), isEmpty);
      expect(kb.regions.length, 11);
      expect(kb.conditions.length, greaterThanOrEqualTo(60));
    });

    test('every referenced image asset exists on disk', () {
      final missing = <String>[];
      void check(String path) {
        if (!File(path).existsSync()) missing.add(path);
      }

      check('assets/images/body/body_front.webp');
      check('assets/images/body/body_back.webp');
      for (final r in kb.regions) {
        check(r.image);
        for (final sp in r.subParts) {
          check(sp.symptomImage);
        }
      }
      for (final n in kb.nodes) {
        for (final o in n.options) {
          check(o.image);
        }
      }
      for (final c in kb.conditions) {
        check(c.image);
      }
      expect(missing, isEmpty);
    });

    test('calibrated front and back body coordinates hit expected regions', () {
      expect(kb.regionAtPoint(BodyView.front, 0.50, 0.10)?.id, 'head');
      expect(kb.regionAtPoint(BodyView.front, 0.50, 0.18)?.id, 'neck');
      expect(kb.regionAtPoint(BodyView.front, 0.50, 0.27)?.id, 'chest');
      expect(kb.regionAtPoint(BodyView.front, 0.50, 0.39)?.id, 'abdomen');
      expect(kb.regionAtPoint(BodyView.back, 0.50, 0.32)?.id, 'back');
      expect(kb.regionAtPoint(BodyView.front, 0.33, 0.26)?.id, 'arm');
      expect(kb.regionAtPoint(BodyView.front, 0.22, 0.51)?.id, 'hand');
      expect(kb.regionAtPoint(BodyView.front, 0.50, 0.49)?.id, 'hip');
      expect(kb.regionAtPoint(BodyView.front, 0.43, 0.69)?.id, 'leg');
      expect(kb.regionAtPoint(BodyView.front, 0.41, 0.92)?.id, 'foot');
    });

    test('bilingual search matches English and Hindi queries', () {
      expect(kb.search('migraine').conditions.any((c) => c.id == 'cond_migraine'), isTrue);
      expect(kb.search('माइग्रेन').conditions.any((c) => c.id == 'cond_migraine'), isTrue);
      expect(kb.search('कमर').subParts.any((sp) => sp.id == 'lower_back'), isTrue);
      expect(kb.search('sinus').subParts.any((sp) => sp.id == 'sinuses'), isTrue);
      expect(kb.search('paracetamol').conditions.isNotEmpty, isTrue);
      expect(kb.search('अजवाइन').conditions.isNotEmpty, isTrue);
      for (final c in kb.conditions) {
        expect(c.medicines, isNotEmpty);
        expect(c.homeRemedies, isNotEmpty);
      }
    });
  });

  group('TriageSession state machine', () {
    test('short-circuits immediately on emergency red flag without delay', () {
      final chest = kb.regionById('chest')!;
      final center = chest.subParts.firstWhere((s) => s.id == 'chest_center');
      final session = TriageSession(kb: kb, region: chest, subPart: center);

      final rfNode = session.currentNode!;
      expect(rfNode.isRedFlagCheck, isTrue);
      final yesOpt = rfNode.options.firstWhere((o) => o.isRedFlag);
      session.selectOption(yesOpt);

      expect(session.stage, TriageStage.completed);
      expect(session.result, isNotNull);
      expect(session.result!.condition.id, 'cond_emergency_cardiac');
      expect(session.result!.effectiveUrgency, UrgencyLevel.emergency);
    });

    test('walks normal branch, supports back navigation, and escalates severe/chronic self-care', () {
      final head = kb.regionById('head')!;
      final forehead = head.subParts.firstWhere((s) => s.id == 'forehead');
      final session = TriageSession(kb: kb, region: head, subPart: forehead);

      // Step 1: No red flags
      final noRf = session.currentNode!.options.firstWhere((o) => !o.isRedFlag);
      session.selectOption(noRf);
      expect(session.stage, TriageStage.questioning);

      // Step 2: Throbbing
      final throb = session.currentNode!.options.firstWhere((o) => o.id == 'hf_throb');
      session.selectOption(throb);
      expect(session.stage, TriageStage.questioning);

      // Back navigation returns to Step 2 cleanly
      expect(session.goBack(), isTrue);
      expect(session.currentNode!.id, 'head_forehead_q1');

      // Re-select throbbing -> migraine
      session.selectOption(throb);
      final mig = session.currentNode!.options.firstWhere((o) => o.id == 'hf_mig');
      session.selectOption(mig);
      expect(session.stage, TriageStage.contextRefine);

      // Severe pain escalates selfCare -> seeDoctor
      session.setIntensity(PainIntensity.severe);
      session.setDuration(SymptomDuration.fewDays);
      session.completeWithContext();

      expect(session.stage, TriageStage.completed);
      final res = session.result!;
      expect(res.condition.id, 'cond_migraine');
      expect(res.effectiveUrgency, UrgencyLevel.seeDoctor);
      expect(res.escalatedByContext, isTrue);

      final summaryEn = HistoryStore.formatDoctorSummary(res, AppLang.en);
      final summaryHi = HistoryStore.formatDoctorSummary(res, AppLang.hi);
      expect(summaryEn, contains('Migraine'));
      expect(summaryHi, contains('माइग्रेन'));
    });
  });
}
