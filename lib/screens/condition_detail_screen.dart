import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';
import '../widgets/kaya_helpers.dart';
import '../widgets/treatment_sections.dart';
import 'triage_flow_screen.dart';

class ConditionDetailScreen extends StatelessWidget {
  const ConditionDetailScreen({
    super.key,
    required this.services,
    required this.condition,
  });

  final KayaServices services;
  final Condition condition;

  @override
  Widget build(BuildContext context) {
    final lang = services.locale.lang;
    final l = KayaL10n(lang);
    final colors = context.colors;
    final region = services.kb.regionById(condition.regionId);
    final related = services.kb.relatedConditions(condition);
    final isEmergency = condition.urgency == UrgencyLevel.emergency;

    return UiScaffold(
      appBar: UiAppBar(
        title: condition.name.of(lang),
        subtitle: region?.name.of(lang),
        actions: [
          UiChip(
            lang.toggled.shortLabel,
            variant: UiChipVariant.soft,
            size: UiSize.sm,
            onTap: () => services.locale.toggle(),
          ),
          const SizedBox(width: UiSpace.sm),
        ],
      ),
      scrollable: true,
      maxWidth: 720,
      bottomBar: region != null && region.subParts.isNotEmpty
          ? UiBottomBar(
              child: isEmergency
                  ? UiButton(
                      l.callEmergency,
                      icon: Icons.call_rounded,
                      variant: UiButtonVariant.danger,
                      size: UiSize.lg,
                      expand: true,
                      onPressed: () => UiUrl.open('tel:112'),
                    )
                  : UiButton(
                      l.checkThisArea,
                      icon: Icons.troubleshoot_rounded,
                      size: UiSize.lg,
                      expand: true,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TriageFlowScreen(
                            services: services,
                            region: region,
                            subPart: region.subParts.first,
                          ),
                        ),
                      ),
                    ),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiCard(
            variant: UiCardVariant.elevated,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnatomyVisualFrame(
                  assetPath: condition.image,
                  size: 84,
                  radius: UiRadius.lg,
                  padding: 4,
                  transparentAsset: isEmergency,
                  tintStatus: isEmergency ? UiStatus.danger : null,
                ),
                const SizedBox(width: UiSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UrgencyBadge(
                        urgency: condition.urgency,
                        l10n: l,
                        size: UiSize.sm,
                      ),
                      const SizedBox(height: UiSpace.sm),
                      Text(
                        condition.name.of(lang),
                        style: context.text.titleLarge,
                      ),
                      const SizedBox(height: UiSpace.xs),
                      Text(
                        '${l.recommendedSpecialist}: ${condition.specialist.of(lang)}',
                        style: context.text.bodySmall?.copyWith(
                          color: colors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: UiSpace.lg),
          UiSection(
            title: l.whatItIs,
            child: UiSurface(
              border: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(condition.summary.of(lang),
                      style: context.text.bodyMedium),
                  const SizedBox(height: UiSpace.md),
                  Text(l.whyItHappens,
                      style: context.text.labelLarge
                          ?.copyWith(color: colors.textMuted)),
                  const SizedBox(height: UiSpace.xs),
                  Text(condition.whyItHappens.of(lang),
                      style: context.text.bodyMedium
                          ?.copyWith(color: colors.textMuted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: UiSpace.lg),
          UiSection(
            title: l.typicalSymptoms,
            child: UiSurface(
              border: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final s in condition.typicalSymptoms.of(lang))
                    Padding(
                      padding: const EdgeInsets.only(bottom: UiSpace.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Icon(Icons.circle,
                                size: 6, color: colors.accent),
                          ),
                          const SizedBox(width: UiSpace.sm),
                          Expanded(child: Text(s)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: UiSpace.lg),
          MedicinesSection(
            medicines: condition.medicines,
            lang: lang,
            l10n: l,
          ),
          const SizedBox(height: UiSpace.lg),
          HomeRemediesSection(
            remedies: condition.homeRemedies,
            lang: lang,
            l10n: l,
            isEmergency: isEmergency,
          ),
          const SizedBox(height: UiSpace.lg),
          UiSection(
            title: l.homeCareTitle,
            child: UiSurface(
              tone: isEmergency ? UiStatus.danger : UiStatus.success,
              border: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final tip in condition.homeCare.of(lang))
                    Padding(
                      padding: const EdgeInsets.only(bottom: UiSpace.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isEmergency
                                ? Icons.priority_high_rounded
                                : Icons.check_rounded,
                            size: 18,
                            color:
                                isEmergency ? colors.danger : colors.success,
                          ),
                          const SizedBox(width: UiSpace.sm),
                          Expanded(child: Text(tip)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: UiSpace.lg),
          UiSection(
            title: l.seekCareTitle,
            child: UiSurface(
              tone: UiStatus.warning,
              border: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final w in condition.seekCareIf.of(lang))
                    Padding(
                      padding: const EdgeInsets.only(bottom: UiSpace.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 18, color: colors.warning),
                          const SizedBox(width: UiSpace.sm),
                          Expanded(child: Text(w)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (related.isNotEmpty) ...[
            const SizedBox(height: UiSpace.lg),
            UiSection(
              title: l.alsoPossible,
              child: UiListGroup(
                children: [
                  for (final alt in related)
                    UiListTile(
                      alt.name.of(lang),
                      subtitle: alt.specialist.of(lang),
                      chevron: true,
                      onTap: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => ConditionDetailScreen(
                            services: services,
                            condition: alt,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: UiSpace.lg),
          UiAlert(
            l.disclaimerBody,
            title: l.disclaimerTitle,
            status: UiStatus.info,
          ),
        ],
      ),
    );
  }
}
