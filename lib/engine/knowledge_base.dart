import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';

class SearchHit {
  const SearchHit({
    required this.regions,
    required this.subParts,
    required this.conditions,
  });

  final List<BodyRegion> regions;
  final List<BodySubPart> subParts;
  final List<Condition> conditions;

  bool get isEmpty => regions.isEmpty && subParts.isEmpty && conditions.isEmpty;
}

class KnowledgeBase {
  KnowledgeBase._({
    required this.regions,
    required this.nodes,
    required this.conditions,
  })  : _regionById = {for (final r in regions) r.id: r},
        _subPartById = {
          for (final r in regions)
            for (final sp in r.subParts) sp.id: sp,
        },
        _nodeById = {for (final n in nodes) n.id: n},
        _conditionById = {for (final c in conditions) c.id: c},
        _optionById = {
          for (final n in nodes)
            for (final o in n.options) o.id: o,
        };

  factory KnowledgeBase.fromJsonString(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final regions = (decoded['regions'] as List)
        .map((e) => BodyRegion.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final nodes = (decoded['nodes'] as List)
        .map((e) => TreeNode.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final conditions = (decoded['conditions'] as List)
        .map((e) => Condition.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return KnowledgeBase._(
      regions: regions,
      nodes: nodes,
      conditions: conditions,
    );
  }

  static Future<KnowledgeBase> loadAsset({
    String path = 'assets/data/knowledge_base.json',
    AssetBundle? bundle,
  }) async {
    final raw = await (bundle ?? rootBundle).loadString(path);
    return KnowledgeBase.fromJsonString(raw);
  }

  final List<BodyRegion> regions;
  final List<TreeNode> nodes;
  final List<Condition> conditions;

  final Map<String, BodyRegion> _regionById;
  final Map<String, BodySubPart> _subPartById;
  final Map<String, TreeNode> _nodeById;
  final Map<String, Condition> _conditionById;
  final Map<String, TreeOption> _optionById;

  BodyRegion? regionById(String id) => _regionById[id];
  BodySubPart? subPartById(String id) => _subPartById[id];
  TreeNode? nodeById(String id) => _nodeById[id];
  Condition? conditionById(String id) => _conditionById[id];
  TreeOption? optionById(String id) => _optionById[id];

  BodyRegion get wholeBodyRegion => _regionById['whole_body']!;

  List<BodyRegion> regionsForView(BodyView view) =>
      regions.where((r) => r.supportsView(view)).toList(growable: false);

  List<Condition> conditionsForRegion(String regionId) =>
      conditions.where((c) => c.regionId == regionId).toList(growable: false);

  List<Condition> relatedConditions(Condition c) => c.relatedIds
      .map(conditionById)
      .whereType<Condition>()
      .toList(growable: false);

  /// Finds the body region hit at normalized image coordinates (nx, ny in 0..1).
  BodyRegion? regionAtPoint(BodyView view, double nx, double ny) {
    final visible = regionsForView(view);
    for (final region in visible) {
      if (region.containsPoint(view, nx, ny)) {
        return region;
      }
    }
    // Generous pin proximity fallback (~0.075 radius) for easy finger taps.
    BodyRegion? nearest;
    var bestDist = 0.075 * 0.075;
    for (final region in visible) {
      final pin = region.pinFor(view);
      if (pin == null) continue;
      final d = pin.distanceSquared(nx, ny);
      if (d < bestDist) {
        bestDist = d;
        nearest = region;
      }
    }
    return nearest;
  }

  /// Searches regions, sub-parts, and conditions across both EN & HI text.
  SearchHit search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return SearchHit(
        regions: regions,
        subParts: const [],
        conditions: conditions,
      );
    }
    final matchedRegions = regions
        .where((r) => r.name.matches(q) || r.subtitle.matches(q))
        .toList(growable: false);
    final matchedSubParts = <BodySubPart>[
      for (final r in regions)
        for (final sp in r.subParts)
          if (sp.name.matches(q) || sp.hint.matches(q)) sp,
    ];
    final matchedConditions = conditions
        .where((c) =>
            c.name.matches(q) ||
            c.summary.matches(q) ||
            c.specialist.matches(q) ||
            c.typicalSymptoms.en.any((s) => s.toLowerCase().contains(q)) ||
            c.typicalSymptoms.hi.any((s) => s.toLowerCase().contains(q)) ||
            c.medicines.any((m) => m.name.matches(q)) ||
            c.homeRemedies.any((hr) => hr.title.matches(q)))
        .toList(growable: false);
    return SearchHit(
      regions: matchedRegions,
      subParts: matchedSubParts,
      conditions: matchedConditions,
    );
  }

  /// Reconstructs an [AssessmentResult] from a persisted [SavedCheck].
  AssessmentResult? hydrateSavedCheck(SavedCheck saved) {
    final region = regionById(saved.regionId);
    final subPart = subPartById(saved.subPartId);
    final condition = conditionById(saved.conditionId);
    if (region == null || subPart == null || condition == null) return null;
    final steps = <DecisionStepRecord>[];
    for (final oid in saved.selectedOptionIds) {
      final opt = optionById(oid);
      if (opt == null) continue;
      steps.add(DecisionStepRecord(
        nodeId: '',
        question: const LocalizedText(en: '', hi: ''),
        optionId: oid,
        answerLabel: opt.label,
        isRedFlag: opt.isRedFlag,
      ));
    }
    return AssessmentResult(
      region: region,
      subPart: subPart,
      condition: condition,
      effectiveUrgency: saved.effectiveUrgency,
      escalatedByContext: saved.escalatedByContext,
      steps: steps,
      timestamp: saved.timestamp,
      intensity: saved.intensity,
      painScore: saved.painScore,
      duration: saved.duration,
      onset: saved.onset,
      character: saved.character,
      modifiers: saved.modifiers,
    );
  }

  /// Validates decision-tree integrity: no dangling links, no cycles, complete EN/HI.
  List<String> validate() {
    final errors = <String>[];
    for (final r in regions) {
      if (r.subParts.isEmpty) {
        errors.add('Region ${r.id} has no subParts');
      }
      for (final sp in r.subParts) {
        if (!_nodeById.containsKey(sp.startNodeId)) {
          errors.add('SubPart ${sp.id} missing startNode ${sp.startNodeId}');
        }
      }
    }
    for (final n in nodes) {
      if (n.options.length < 2) {
        errors.add('Node ${n.id} has fewer than 2 options');
      }
      for (final o in n.options) {
        final hasNext = o.nextNodeId != null;
        final hasCond = o.conditionId != null;
        if (hasNext == hasCond) {
          errors.add('Option ${o.id} must have XOR nextNodeId/conditionId');
        }
        if (hasNext && !_nodeById.containsKey(o.nextNodeId)) {
          errors.add('Option ${o.id} points to missing node ${o.nextNodeId}');
        }
        if (hasCond && !_conditionById.containsKey(o.conditionId)) {
          errors.add(
              'Option ${o.id} points to missing condition ${o.conditionId}');
        }
      }
    }
    // Cycle check from every subPart startNode
    for (final r in regions) {
      for (final sp in r.subParts) {
        _checkCycles(sp.startNodeId, <String>{}, errors);
      }
    }
    for (final c in conditions) {
      if (!_regionById.containsKey(c.regionId)) {
        errors.add('Condition ${c.id} has invalid regionId ${c.regionId}');
      }
      if (c.medicines.isEmpty) {
        errors.add('Condition ${c.id} has no medicines');
      }
      if (c.homeRemedies.isEmpty) {
        errors.add('Condition ${c.id} has no homeRemedies');
      }
      for (final rel in c.relatedIds) {
        if (!_conditionById.containsKey(rel)) {
          errors.add('Condition ${c.id} has dangling relatedId $rel');
        }
      }
    }
    return errors;
  }

  void _checkCycles(String nodeId, Set<String> path, List<String> errors) {
    if (!path.add(nodeId)) {
      errors.add('Cycle detected at node $nodeId');
      return;
    }
    final node = _nodeById[nodeId];
    if (node != null) {
      for (final o in node.options) {
        if (o.nextNodeId != null) {
          _checkCycles(o.nextNodeId!, path, errors);
        }
      }
    }
    path.remove(nodeId);
  }
}
