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
  SymptomDuration _duration = SymptomDuration.fewDays;

  TriageStage get stage => _stage;
  TreeNode? get currentNode =>
      _stage == TriageStage.questioning ? kb.nodeById(_currentNodeId) : null;
  List<DecisionStepRecord> get history => List.unmodifiable(_history);
  Condition? get matchedCondition => _matchedCondition;
  AssessmentResult? get result => _result;
  PainIntensity get intensity => _intensity;
  SymptomDuration get duration => _duration;

  bool get canGoBack =>
      _stage == TriageStage.contextRefine || _history.isNotEmpty;

  int get currentStepNumber {
    if (_stage == TriageStage.contextRefine) return _history.length + 1;
    if (_stage == TriageStage.completed) return _history.length + 1;
    return _history.length + 1;
  }

  /// Estimates total steps remaining along longest remaining path + 1 context step.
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
      // Zero delay for emergency red flags: jump straight to urgent guidance.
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
    if (_intensity == value) return;
    _intensity = value;
    notifyListeners();
  }

  void setDuration(SymptomDuration value) {
    if (_duration == value) return;
    _duration = value;
    notifyListeners();
  }

  void completeWithContext() {
    final cond = _matchedCondition;
    if (cond == null) return;

    var effective = cond.urgency;
    var escalated = false;
    if (effective == UrgencyLevel.selfCare &&
        (_intensity == PainIntensity.severe ||
            _duration == SymptomDuration.overTwoWeeks)) {
      effective = UrgencyLevel.seeDoctor;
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
      duration: _duration,
    );
    _stage = TriageStage.completed;
    notifyListeners();
  }

  /// Steps back one decision; returns false if already at the root question.
  bool goBack() {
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
