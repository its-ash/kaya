import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';
import 'kaya_helpers.dart';

/// Illustrated symptom choice card used in Kaya's visual decision tree.
class SymptomOptionCard extends StatelessWidget {
  const SymptomOptionCard({
    super.key,
    required this.option,
    required this.lang,
    required this.onTap,
  });

  final TreeOption option;
  final AppLang lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDanger = option.isRedFlag;
    final dangerTone = colors.tone(UiStatus.danger);

    return Material(
      color: isDanger ? dangerTone.soft : colors.surface,
      borderRadius: BorderRadius.circular(UiRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(UiRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(UiSpace.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(UiRadius.lg),
            border: Border.all(
              color: isDanger
                  ? dangerTone.color.withValues(alpha: 0.45)
                  : colors.border,
              width: isDanger ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              AnatomyVisualFrame(
                assetPath: option.image,
                size: 58,
                radius: UiRadius.md,
                padding: 4,
                transparentAsset: true,
                tintStatus: isDanger ? UiStatus.danger : UiStatus.accent,
              ),
              const SizedBox(width: UiSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label.of(lang),
                      style: context.text.titleSmall?.copyWith(
                        color: isDanger ? dangerTone.onSoft : colors.text,
                      ),
                    ),
                    if (option.hint != null) ...[
                      const SizedBox(height: UiSpace.xs),
                      Text(
                        option.hint!.of(lang),
                        style: context.text.bodySmall?.copyWith(
                          color: isDanger
                              ? dangerTone.onSoft.withValues(alpha: 0.85)
                              : colors.textSubtle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: UiSpace.sm),
              Icon(
                isDanger
                    ? Icons.warning_amber_rounded
                    : Icons.chevron_right_rounded,
                size: 22,
                color: isDanger ? dangerTone.color : colors.textSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
