import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';

class HistoryStore extends ChangeNotifier {
  HistoryStore(this._prefs) {
    _load();
  }

  static const _storageKey = 'kaya_history_v1';
  static const _maxEntries = 50;

  final SharedPreferences _prefs;
  List<SavedCheck> _items = const [];

  List<SavedCheck> get items => _items;
  bool get isEmpty => _items.isEmpty;

  void _load() {
    final raw = _prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _items = decoded
          .map((e) => SavedCheck.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    } catch (_) {
      _items = const [];
    }
  }

  Future<void> addResult(AssessmentResult result) async {
    final entry = SavedCheck.fromResult(result);
    final updated = [entry, ..._items];
    _items = updated.length > _maxEntries
        ? updated.sublist(0, _maxEntries)
        : updated;
    notifyListeners();
    await _save();
  }

  Future<void> removeById(String id) async {
    _items = _items.where((e) => e.id != id).toList(growable: false);
    notifyListeners();
    await _save();
  }

  Future<void> clear() async {
    _items = const [];
    notifyListeners();
    await _prefs.remove(_storageKey);
  }

  Future<void> _save() async {
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await _prefs.setString(_storageKey, encoded);
  }

  static String formatDoctorSummary(AssessmentResult r, AppLang lang) {
    final l = KayaL10n(lang);
    final buf = StringBuffer()
      ..writeln('${l.appName} — ${l.t('Symptom Check Summary', 'लक्षण जांच सारांश')}')
      ..writeln('${l.t('Area', 'अंग')}: ${r.region.name.of(lang)} › ${r.subPart.name.of(lang)}')
      ..writeln('${l.t('Suggested Issue', 'संभावित समस्या')}: ${r.condition.name.of(lang)}')
      ..writeln('${l.t('Care Level', 'देखभाल स्तर')}: ${_urgencyText(r.effectiveUrgency, l)}')
      ..writeln('${l.t('Specialist', 'विशेषज्ञ')}: ${r.condition.specialist.of(lang)}');
    if (r.intensity != null) {
      buf.writeln('${l.t('Intensity', 'तीव्रता')}: ${_intensityText(r.intensity!, l)}');
    }
    if (r.duration != null) {
      buf.writeln('${l.t('Duration', 'अवधि')}: ${_durationText(r.duration!, l)}');
    }
    if (r.steps.isNotEmpty) {
      buf.writeln('${l.t('Selected Symptoms', 'चुने गए लक्षण')}:');
      for (final step in r.steps) {
        buf.writeln('• ${step.answerLabel.of(lang)}');
      }
    }
    if (r.condition.medicines.isNotEmpty) {
      buf.writeln(
        '${l.t('Reference Medicines (confirm with doctor)', 'संदर्भ दवाइयां (डॉक्टर से पुष्टि करें)')}: '
        '${r.condition.medicines.map((m) => m.name.of(lang)).join(', ')}',
      );
    }
    buf.writeln('\n${l.disclaimerBody}');
    return buf.toString().trim();
  }

  static String _urgencyText(UrgencyLevel u, KayaL10n l) => switch (u) {
        UrgencyLevel.selfCare => l.urgencySelfCare,
        UrgencyLevel.seeDoctor => l.urgencySeeDoctor,
        UrgencyLevel.urgent => l.urgencyUrgent,
        UrgencyLevel.emergency => l.urgencyEmergency,
      };

  static String _intensityText(PainIntensity p, KayaL10n l) => switch (p) {
        PainIntensity.mild => l.mild,
        PainIntensity.moderate => l.moderate,
        PainIntensity.severe => l.severe,
      };

  static String _durationText(SymptomDuration d, KayaL10n l) => switch (d) {
        SymptomDuration.hours => l.durHours,
        SymptomDuration.fewDays => l.durFewDays,
        SymptomDuration.oneToTwoWeeks => l.durWeeks,
        SymptomDuration.overTwoWeeks => l.durChronic,
      };
}
