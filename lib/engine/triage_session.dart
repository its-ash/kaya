import 'package:flutter/foundation.dart';

import 'knowledge_base.dart';
import 'models.dart';

enum TriageStage { questioning, contextRefine, completed }

class TriageSession extends ChangeNotifier {
  TriageSession({
    required this.kb,
    required this.region,
    required this.subPart,
  }) : _currentNodeId = subPart.startNodeId;

  final KnowledgeBase kb;
  final BodyRegion region;
  final BodySubPart subPart;

  String _currentNodeId;
  final List<DecisionStepRecord> _history = [];
  Condition? _matchedCondition;
  AssessmentResult? _result;
  TriageStage _stage = TriageStage.questioning;

  PainIntensity _intensity = PainIntensity.moderate;
  int _painScore = 5;
  SymptomDuration _duration = SymptomDuration.fewDays;
  SymptomOnset _onset = SymptomOnset.gradual;
  SymptomCharacter _character = SymptomCharacter.dullPressure;
  final Set<ClinicalModifier> _modifiers = {};

  TriageStage get stage => _stage;
  TreeNode? get currentNode =>
      _stage == TriageStage.questioning ? kb.nodeById(_currentNodeId) : null;
  List<DecisionStepRecord> get history => List.unmodifiable(_history);
  Condition? get matchedCondition => _matchedCondition;
  AssessmentResult? get result => _result;

  PainIntensity get intensity => _intensity;
  int get painScore => _painScore;
  SymptomDuration get duration => _duration;
  SymptomOnset get onset => _onset;
  SymptomCharacter get character => _character;
  Set<ClinicalModifier> get modifiers => Set.unmodifiable(_modifiers);

  bool get canGoBack =>
      _stage == TriageStage.contextRefine || _history.isNotEmpty;

  int get currentStepNumber => _history.length + 1;

  int get estimatedTotalSteps {
    if (_stage == TriageStage.completed) return _history.length + 1;
    if (_stage == TriageStage.contextRefine) return _history.length + 1;
    return _history.length + _maxDepthFrom(_currentNodeId) + 1;
  }

  double get progress {
    if (_stage == TriageStage.completed) return 1.0;
    final total = estimatedTotalSteps;
    if (total <= 0) return 0.2;
    return (currentStepNumber / total).clamp(0.15, 0.95);
  }

  int _maxDepthFrom(String nodeId) {
    final node = kb.nodeById(nodeId);
    if (node == null) return 0;
    var best = 1;
    for (final opt in node.options) {
      if (opt.nextNodeId != null) {
        final d = 1 + _maxDepthFrom(opt.nextNodeId!);
        if (d > best) best = d;
      }
    }
    return best;
  }

  void selectOption(TreeOption option) {
    final node = currentNode;
    if (node == null) return;

    _history.add(DecisionStepRecord(
      nodeId: node.id,
      question: node.question,
      optionId: option.id,
      answerLabel: option.label,
      isRedFlag: option.isRedFlag,
    ));

    if (option.conditionId != null) {
      final cond = kb.conditionById(option.conditionId!)!;
      _matchedCondition = cond;
      if (cond.urgency == UrgencyLevel.emergency || option.isRedFlag) {
        _result = AssessmentResult(
          region: region,
          subPart: subPart,
          condition: cond,
          effectiveUrgency: cond.urgency,
          escalatedByContext: false,
          steps: List.unmodifiable(_history),
          timestamp: DateTime.now(),
        );
        _stage = TriageStage.completed;
      } else {
        _stage = TriageStage.contextRefine;
      }
      notifyListeners();
      return;
    }

    if (option.nextNodeId != null) {
      _currentNodeId = option.nextNodeId!;
      notifyListeners();
    }
  }

  void setIntensity(PainIntensity value) {
    _intensity = value;
    _painScore = switch (value) {
      PainIntensity.mild => 2,
      PainIntensity.moderate => 5,
      PainIntensity.severe => 8,
    };
    notifyListeners();
  }

  void setPainScore(int score) {
    final clamped = score.clamp(1, 10);
    _painScore = clamped;
    _intensity = clamped <= 3
        ? PainIntensity.mild
        : (clamped <= 6 ? PainIntensity.moderate : PainIntensity.severe);
    notifyListeners();
  }

  void setDuration(SymptomDuration value) {
    if (_duration == value) return;
    _duration = value;
    notifyListeners();
  }

  void setOnset(SymptomOnset value) {
    if (_onset == value) return;
    _onset = value;
    notifyListeners();
  }

  void setCharacter(SymptomCharacter value) {
    if (_character == value) return;
    _character = value;
    notifyListeners();
  }

  void toggleModifier(ClinicalModifier mod) {
    if (!_modifiers.remove(mod)) {
      _modifiers.add(mod);
    }
    notifyListeners();
  }

  void completeWithContext() {
    final cond = _matchedCondition;
    if (cond == null) return;

    var effective = cond.urgency;
    var escalated = false;
    final pickedWarnFollowUp = _history.any((s) => s.optionId.endsWith('_warn'));
    final hasSystemicFlag = _modifiers.contains(ClinicalModifier.feverChills) ||
        _modifiers.contains(ClinicalModifier.worseBreathing) ||
        _modifiers.contains(ClinicalModifier.radiating);

    if (effective == UrgencyLevel.selfCare &&
        (_intensity == PainIntensity.severe ||
            _painScore >= 8 ||
            _duration == SymptomDuration.overTwoWeeks ||
            pickedWarnFollowUp ||
            hasSystemicFlag)) {
      effective = UrgencyLevel.seeDoctor;
      escalated = true;
    } else if (effective == UrgencyLevel.seeDoctor &&
        _painScore >= 9 &&
        _onset == SymptomOnset.sudden &&
        hasSystemicFlag) {
      effective = UrgencyLevel.urgent;
      escalated = true;
    }

    _result = AssessmentResult(
      region: region,
      subPart: subPart,
      condition: cond,
      effectiveUrgency: effective,
      escalatedByContext: escalated,
      steps: List.unmodifiable(_history),
      timestamp: DateTime.now(),
      intensity: _intensity,
      painScore: _painScore,
      duration: _duration,
      onset: _onset,
      character: _character,
      modifiers: Set.unmodifiable(_modifiers),
    );
    _stage = TriageStage.completed;
    notifyListeners();
  }

  bool goBack() {
    if (_stage == TriageStage.contextRefine) {
      if (_history.isEmpty) return false;
      final last = _history.removeLast();
      _matchedCondition = null;
      _result = null;
      _currentNodeId = last.nodeId;
      _stage = TriageStage.questioning;
      notifyListeners();
      return true;
    }
    if (_history.isEmpty) return false;
    final last = _history.removeLast();
    _matchedCondition = null;
    _result = null;
    _currentNodeId = last.nodeId;
    _stage = TriageStage.questioning;
    notifyListeners();
    return true;
  }
}
