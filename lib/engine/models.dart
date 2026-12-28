import '../l10n/kaya_l10n.dart';

class LocalizedText {
  const LocalizedText({required this.en, required this.hi});

  factory LocalizedText.fromJson(Map<String, dynamic> json) => LocalizedText(
        en: json['en'] as String,
        hi: json['hi'] as String,
      );

  final String en;
  final String hi;

  String of(AppLang lang) => lang == AppLang.hi ? hi : en;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return en.toLowerCase().contains(q) || hi.toLowerCase().contains(q);
  }
}

class LocalizedList {
  const LocalizedList({required this.en, required this.hi});

  factory LocalizedList.fromJson(Map<String, dynamic> json) => LocalizedList(
        en: (json['en'] as List).cast<String>(),
        hi: (json['hi'] as List).cast<String>(),
      );

  final List<String> en;
  final List<String> hi;

  List<String> of(AppLang lang) => lang == AppLang.hi ? hi : en;
}

enum BodyView { front, back }

enum UrgencyLevel {
  selfCare('selfCare', 0),
  seeDoctor('seeDoctor', 1),
  urgent('urgent', 2),
  emergency('emergency', 3);

  const UrgencyLevel(this.wire, this.rank);

  final String wire;
  final int rank;

  static UrgencyLevel fromWire(String wire) => UrgencyLevel.values.firstWhere(
        (u) => u.wire == wire,
        orElse: () => UrgencyLevel.seeDoctor,
      );
}

enum MedicineType {
  otc('otc'),
  prescription('prescription'),
  emergency('emergency');

  const MedicineType(this.wire);
  final String wire;

  static MedicineType fromWire(String wire) => MedicineType.values.firstWhere(
        (m) => m.wire == wire,
        orElse: () => MedicineType.prescription,
      );
}

class MedicineInfo {
  const MedicineInfo({
    required this.name,
    required this.type,
    required this.purpose,
  });

  factory MedicineInfo.fromJson(Map<String, dynamic> json) => MedicineInfo(
        name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
        type: MedicineType.fromWire(json['type'] as String),
        purpose:
            LocalizedText.fromJson(json['purpose'] as Map<String, dynamic>),
      );

  final LocalizedText name;
  final MedicineType type;
  final LocalizedText purpose;
}

class HomeRemedy {
  const HomeRemedy({
    required this.title,
    required this.howTo,
  });

  factory HomeRemedy.fromJson(Map<String, dynamic> json) => HomeRemedy(
        title: LocalizedText.fromJson(json['title'] as Map<String, dynamic>),
        howTo: LocalizedText.fromJson(json['howTo'] as Map<String, dynamic>),
      );

  final LocalizedText title;
  final LocalizedText howTo;
}

enum PainIntensity {
  mild('mild'),
  moderate('moderate'),
  severe('severe');

  const PainIntensity(this.wire);
  final String wire;

  static PainIntensity fromWire(String? w) => PainIntensity.values.firstWhere(
        (e) => e.wire == w,
        orElse: () => PainIntensity.moderate,
      );
}

enum SymptomDuration {
  hours('hours'),
  fewDays('fewDays'),
  oneToTwoWeeks('oneToTwoWeeks'),
  overTwoWeeks('overTwoWeeks');

  const SymptomDuration(this.wire);
  final String wire;

  static SymptomDuration fromWire(String? w) =>
      SymptomDuration.values.firstWhere(
        (e) => e.wire == w,
        orElse: () => SymptomDuration.fewDays,
      );
}

enum SymptomOnset {
  sudden('sudden'),
  gradual('gradual'),
  episodic('episodic'),
  afterStrain('afterStrain');

  const SymptomOnset(this.wire);
  final String wire;

  static SymptomOnset fromWire(String? w) => SymptomOnset.values.firstWhere(
        (e) => e.wire == w,
        orElse: () => SymptomOnset.gradual,
      );
}

enum SymptomCharacter {
  sharp('sharp'),
  dullPressure('dullPressure'),
  burningThrobbing('burningThrobbing'),
  stiffNumb('stiffNumb');

  const SymptomCharacter(this.wire);
  final String wire;

  static SymptomCharacter fromWire(String? w) =>
      SymptomCharacter.values.firstWhere(
        (e) => e.wire == w,
        orElse: () => SymptomCharacter.dullPressure,
      );
}

enum ClinicalModifier {
  worseMovement('worseMovement'),
  worseBreathing('worseBreathing'),
  mealRelated('mealRelated'),
  feverChills('feverChills'),
  nausea('nausea'),
  dizziness('dizziness'),
  radiating('radiating');

  const ClinicalModifier(this.wire);
  final String wire;

  static ClinicalModifier? tryFromWire(String w) {
    for (final m in ClinicalModifier.values) {
      if (m.wire == w) return m;
    }
    return null;
  }
}

class NormPoint {
  const NormPoint(this.x, this.y);

  factory NormPoint.fromJson(List<dynamic> list) => NormPoint(
        (list[0] as num).toDouble(),
        (list[1] as num).toDouble(),
      );

  final double x;
  final double y;

  double distanceSquared(double px, double py) {
    final dx = x - px;
    final dy = y - py;
    return dx * dx + dy * dy;
  }
}

class NormBox {
  const NormBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  factory NormBox.fromJson(List<dynamic> list) => NormBox(
        left: (list[0] as num).toDouble(),
        top: (list[1] as num).toDouble(),
        right: (list[2] as num).toDouble(),
        bottom: (list[3] as num).toDouble(),
      );

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool contains(double x, double y) =>
      x >= left && x <= right && y >= top && y <= bottom;
}

class BodySubPart {
  const BodySubPart({
    required this.id,
    required this.regionId,
    required this.name,
    required this.hint,
    required this.view,
    required this.bodyPin,
    required this.regionPin,
    required this.startNodeId,
    required this.symptomImage,
  });

  factory BodySubPart.fromJson(String regionId, Map<String, dynamic> json) =>
      BodySubPart(
        id: json['id'] as String,
        regionId: regionId,
        name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
        hint: LocalizedText.fromJson(json['hint'] as Map<String, dynamic>),
        view: json['view'] as String,
        bodyPin: NormPoint.fromJson(json['bodyPin'] as List<dynamic>),
        regionPin: NormPoint.fromJson(json['regionPin'] as List<dynamic>),
        startNodeId: json['startNodeId'] as String,
        symptomImage: json['symptomImage'] as String,
      );

  final String id;
  final String regionId;
  final LocalizedText name;
  final LocalizedText hint;
  final String view;
  final NormPoint bodyPin;
  final NormPoint regionPin;
  final String startNodeId;
  final String symptomImage;
}

class BodyRegion {
  const BodyRegion({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.image,
    required this.views,
    required this.frontPin,
    required this.backPin,
    required this.frontBoxes,
    required this.backBoxes,
    required this.zoomCenter,
    required this.zoomScale,
    required this.subParts,
  });

  factory BodyRegion.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    return BodyRegion(
      id: id,
      name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
      subtitle:
          LocalizedText.fromJson(json['subtitle'] as Map<String, dynamic>),
      image: json['image'] as String,
      views: (json['views'] as List).cast<String>(),
      frontPin: json['frontPin'] == null
          ? null
          : NormPoint.fromJson(json['frontPin'] as List<dynamic>),
      backPin: json['backPin'] == null
          ? null
          : NormPoint.fromJson(json['backPin'] as List<dynamic>),
      frontBoxes: (json['frontBoxes'] as List)
          .map((e) => NormBox.fromJson(e as List<dynamic>))
          .toList(growable: false),
      backBoxes: (json['backBoxes'] as List)
          .map((e) => NormBox.fromJson(e as List<dynamic>))
          .toList(growable: false),
      zoomCenter: NormPoint.fromJson(json['zoomCenter'] as List<dynamic>),
      zoomScale: (json['zoomScale'] as num).toDouble(),
      subParts: (json['subParts'] as List)
          .map((e) => BodySubPart.fromJson(id, e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String id;
  final LocalizedText name;
  final LocalizedText subtitle;
  final String image;
  final List<String> views;
  final NormPoint? frontPin;
  final NormPoint? backPin;
  final List<NormBox> frontBoxes;
  final List<NormBox> backBoxes;
  final NormPoint zoomCenter;
  final double zoomScale;
  final List<BodySubPart> subParts;

  bool get isWholeBody => id == 'whole_body';

  bool supportsView(BodyView view) => views.contains(view.name);

  NormPoint? pinFor(BodyView view) =>
      view == BodyView.front ? frontPin : backPin;

  List<NormBox> boxesFor(BodyView view) =>
      view == BodyView.front ? frontBoxes : backBoxes;

  bool containsPoint(BodyView view, double x, double y) =>
      boxesFor(view).any((b) => b.contains(x, y));
}

class TreeOption {
  const TreeOption({
    required this.id,
    required this.label,
    required this.image,
    required this.isRedFlag,
    this.hint,
    this.nextNodeId,
    this.conditionId,
  });

  factory TreeOption.fromJson(Map<String, dynamic> json) => TreeOption(
        id: json['id'] as String,
        label: LocalizedText.fromJson(json['label'] as Map<String, dynamic>),
        image: json['image'] as String,
        isRedFlag: json['isRedFlag'] as bool? ?? false,
        hint: json['hint'] == null
            ? null
            : LocalizedText.fromJson(json['hint'] as Map<String, dynamic>),
        nextNodeId: json['nextNodeId'] as String?,
        conditionId: json['conditionId'] as String?,
      );

  final String id;
  final LocalizedText label;
  final String image;
  final bool isRedFlag;
  final LocalizedText? hint;
  final String? nextNodeId;
  final String? conditionId;
}

class TreeNode {
  const TreeNode({
    required this.id,
    required this.question,
    required this.options,
    required this.isRedFlagCheck,
    this.subtitle,
  });

  factory TreeNode.fromJson(Map<String, dynamic> json) => TreeNode(
        id: json['id'] as String,
        question:
            LocalizedText.fromJson(json['question'] as Map<String, dynamic>),
        subtitle: json['subtitle'] == null
            ? null
            : LocalizedText.fromJson(json['subtitle'] as Map<String, dynamic>),
        isRedFlagCheck: json['isRedFlagCheck'] as bool? ?? false,
        options: (json['options'] as List)
            .map((e) => TreeOption.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );

  final String id;
  final LocalizedText question;
  final LocalizedText? subtitle;
  final bool isRedFlagCheck;
  final List<TreeOption> options;
}

class Condition {
  const Condition({
    required this.id,
    required this.regionId,
    required this.urgency,
    required this.name,
    required this.specialist,
    required this.summary,
    required this.whyItHappens,
    required this.typicalSymptoms,
    required this.homeCare,
    required this.seekCareIf,
    required this.medicines,
    required this.homeRemedies,
    required this.relatedIds,
    required this.image,
  });

  factory Condition.fromJson(Map<String, dynamic> json) => Condition(
        id: json['id'] as String,
        regionId: json['regionId'] as String,
        urgency: UrgencyLevel.fromWire(json['urgency'] as String),
        name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
        specialist:
            LocalizedText.fromJson(json['specialist'] as Map<String, dynamic>),
        summary:
            LocalizedText.fromJson(json['summary'] as Map<String, dynamic>),
        whyItHappens: LocalizedText.fromJson(
            json['whyItHappens'] as Map<String, dynamic>),
        typicalSymptoms: LocalizedList.fromJson(
            json['typicalSymptoms'] as Map<String, dynamic>),
        homeCare:
            LocalizedList.fromJson(json['homeCare'] as Map<String, dynamic>),
        seekCareIf:
            LocalizedList.fromJson(json['seekCareIf'] as Map<String, dynamic>),
        medicines: (json['medicines'] as List? ?? const [])
            .map((e) => MedicineInfo.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        homeRemedies: (json['homeRemedies'] as List? ?? const [])
            .map((e) => HomeRemedy.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        relatedIds: (json['relatedIds'] as List).cast<String>(),
        image: json['image'] as String,
      );

  final String id;
  final String regionId;
  final UrgencyLevel urgency;
  final LocalizedText name;
  final LocalizedText specialist;
  final LocalizedText summary;
  final LocalizedText whyItHappens;
  final LocalizedList typicalSymptoms;
  final LocalizedList homeCare;
  final LocalizedList seekCareIf;
  final List<MedicineInfo> medicines;
  final List<HomeRemedy> homeRemedies;
  final List<String> relatedIds;
  final String image;
}

class DecisionStepRecord {
  const DecisionStepRecord({
    required this.nodeId,
    required this.question,
    required this.optionId,
    required this.answerLabel,
    required this.isRedFlag,
  });

  final String nodeId;
  final LocalizedText question;
  final String optionId;
  final LocalizedText answerLabel;
  final bool isRedFlag;
}

class AssessmentResult {
  const AssessmentResult({
    required this.region,
    required this.subPart,
    required this.condition,
    required this.effectiveUrgency,
    required this.escalatedByContext,
    required this.steps,
    required this.timestamp,
    this.intensity,
    this.painScore,
    this.duration,
    this.onset,
    this.character,
    this.modifiers = const {},
  });

  final BodyRegion region;
  final BodySubPart subPart;
  final Condition condition;
  final UrgencyLevel effectiveUrgency;
  final bool escalatedByContext;
  final List<DecisionStepRecord> steps;
  final DateTime timestamp;
  final PainIntensity? intensity;
  final int? painScore;
  final SymptomDuration? duration;
  final SymptomOnset? onset;
  final SymptomCharacter? character;
  final Set<ClinicalModifier> modifiers;
}

class SavedCheck {
  const SavedCheck({
    required this.id,
    required this.timestampMs,
    required this.regionId,
    required this.subPartId,
    required this.conditionId,
    required this.effectiveUrgencyWire,
    required this.escalatedByContext,
    required this.selectedOptionIds,
    this.intensityWire,
    this.painScore,
    this.durationWire,
    this.onsetWire,
    this.characterWire,
    this.modifierWires = const [],
  });

  factory SavedCheck.fromResult(AssessmentResult r) => SavedCheck(
        id: '${r.timestamp.microsecondsSinceEpoch}',
        timestampMs: r.timestamp.millisecondsSinceEpoch,
        regionId: r.region.id,
        subPartId: r.subPart.id,
        conditionId: r.condition.id,
        effectiveUrgencyWire: r.effectiveUrgency.wire,
        escalatedByContext: r.escalatedByContext,
        selectedOptionIds:
            r.steps.map((s) => s.optionId).toList(growable: false),
        intensityWire: r.intensity?.wire,
        painScore: r.painScore,
        durationWire: r.duration?.wire,
        onsetWire: r.onset?.wire,
        characterWire: r.character?.wire,
        modifierWires: r.modifiers.map((m) => m.wire).toList(growable: false),
      );

  factory SavedCheck.fromJson(Map<String, dynamic> json) => SavedCheck(
        id: json['id'] as String,
        timestampMs: (json['timestampMs'] as num).toInt(),
        regionId: json['regionId'] as String,
        subPartId: json['subPartId'] as String,
        conditionId: json['conditionId'] as String,
        effectiveUrgencyWire: json['effectiveUrgencyWire'] as String,
        escalatedByContext: json['escalatedByContext'] as bool? ?? false,
        selectedOptionIds:
            (json['selectedOptionIds'] as List).cast<String>(),
        intensityWire: json['intensityWire'] as String?,
        painScore: (json['painScore'] as num?)?.toInt(),
        durationWire: json['durationWire'] as String?,
        onsetWire: json['onsetWire'] as String?,
        characterWire: json['characterWire'] as String?,
        modifierWires:
            (json['modifierWires'] as List?)?.cast<String>() ?? const [],
      );

  final String id;
  final int timestampMs;
  final String regionId;
  final String subPartId;
  final String conditionId;
  final String effectiveUrgencyWire;
  final bool escalatedByContext;
  final List<String> selectedOptionIds;
  final String? intensityWire;
  final int? painScore;
  final String? durationWire;
  final String? onsetWire;
  final String? characterWire;
  final List<String> modifierWires;

  DateTime get timestamp => DateTime.fromMillisecondsSinceEpoch(timestampMs);
  UrgencyLevel get effectiveUrgency =>
      UrgencyLevel.fromWire(effectiveUrgencyWire);
  PainIntensity? get intensity =>
      intensityWire == null ? null : PainIntensity.fromWire(intensityWire);
  SymptomDuration? get duration =>
      durationWire == null ? null : SymptomDuration.fromWire(durationWire);
  SymptomOnset? get onset =>
      onsetWire == null ? null : SymptomOnset.fromWire(onsetWire);
  SymptomCharacter? get character =>
      characterWire == null ? null : SymptomCharacter.fromWire(characterWire);
  Set<ClinicalModifier> get modifiers =>
      modifierWires.map(ClinicalModifier.tryFromWire).whereType<ClinicalModifier>().toSet();

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestampMs': timestampMs,
        'regionId': regionId,
        'subPartId': subPartId,
        'conditionId': conditionId,
        'effectiveUrgencyWire': effectiveUrgencyWire,
        'escalatedByContext': escalatedByContext,
        'selectedOptionIds': selectedOptionIds,
        if (intensityWire != null) 'intensityWire': intensityWire,
        if (painScore != null) 'painScore': painScore,
        if (durationWire != null) 'durationWire': durationWire,
        if (onsetWire != null) 'onsetWire': onsetWire,
        if (characterWire != null) 'characterWire': characterWire,
        if (modifierWires.isNotEmpty) 'modifierWires': modifierWires,
      };
}
