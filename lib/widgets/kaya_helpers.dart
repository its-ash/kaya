import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../engine/knowledge_base.dart';
import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';
import '../state/history_store.dart';

class KayaServices {
  const KayaServices({
    required this.kb,
    required this.locale,
    required this.history,
  });

  final KnowledgeBase kb;
  final LocaleController locale;
  final HistoryStore history;
}

UiStatus statusForUrgency(UrgencyLevel urgency) => switch (urgency) {
      UrgencyLevel.selfCare => UiStatus.success,
      UrgencyLevel.seeDoctor => UiStatus.info,
      UrgencyLevel.urgent => UiStatus.warning,
      UrgencyLevel.emergency => UiStatus.danger,
    };

IconData iconForUrgency(UrgencyLevel urgency) => switch (urgency) {
      UrgencyLevel.selfCare => Icons.spa_rounded,
      UrgencyLevel.seeDoctor => Icons.medical_services_rounded,
      UrgencyLevel.urgent => Icons.priority_high_rounded,
      UrgencyLevel.emergency => Icons.emergency_rounded,
    };

String labelForUrgency(UrgencyLevel urgency, KayaL10n l) => switch (urgency) {
      UrgencyLevel.selfCare => l.urgencySelfCare,
      UrgencyLevel.seeDoctor => l.urgencySeeDoctor,
      UrgencyLevel.urgent => l.urgencyUrgent,
      UrgencyLevel.emergency => l.urgencyEmergency,
    };

class UrgencyBadge extends StatelessWidget {
  const UrgencyBadge({
    super.key,
    required this.urgency,
    required this.l10n,
    this.size = UiSize.md,
  });

  final UrgencyLevel urgency;
  final KayaL10n l10n;
  final UiSize size;

  @override
  Widget build(BuildContext context) {
    return UiStatusPill(
      labelForUrgency(urgency, l10n),
      status: statusForUrgency(urgency),
      icon: iconForUrgency(urgency),
      pulse: urgency == UrgencyLevel.emergency,
      size: size,
    );
  }
}

/// Studio-framed display container for 3D anatomy & symptom illustrations.
/// Renders cleanly in both Light and Dark mode without harsh box seams.
class AnatomyVisualFrame extends StatelessWidget {
  const AnatomyVisualFrame({
    super.key,
    required this.assetPath,
    this.size = 64,
    this.radius = UiRadius.md,
    this.padding = 4,
    this.transparentAsset = false,
    this.tintStatus,
  });

  final String assetPath;
  final double size;
  final double radius;
  final double padding;
  final bool transparentAsset;
  final UiStatus? tintStatus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = transparentAsset
        ? (tintStatus != null
            ? colors.tone(tintStatus!).soft
            : colors.accentSoft)
        : (context.isDark
            ? const Color(0xFFF3F6FA)
            : colors.background);
    final border = tintStatus != null
        ? colors.tone(tintStatus!).color.withValues(alpha: 0.28)
        : colors.border;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          cacheWidth: (size * 2.5).round().clamp(64, 512),
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => Icon(
            Icons.healing_rounded,
            color: colors.accent,
            size: size * 0.48,
          ),
        ),
      ),
    );
  }
}
