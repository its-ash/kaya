import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';
import '../state/history_store.dart';
import '../widgets/kaya_helpers.dart';
import '../widgets/treatment_sections.dart';
import 'condition_detail_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.services,
    required this.result,
  });

  final KayaServices services;
  final AssessmentResult result;

  @override
  Widget build(BuildContext context) {
    final lang = services.locale.lang;
    final l = KayaL10n(lang);
    final colors = context.colors;
    final cond = result.condition;
    final isEmergency = result.effectiveUrgency == UrgencyLevel.emergency;
    final related = services.kb.relatedConditions(cond);
    final summaryText = HistoryStore.formatDoctorSummary(result, lang);

    return UiScaffold(
      appBar: UiAppBar(
        title: result.subPart.name.of(lang),
        subtitle: result.region.name.of(lang),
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
      bottomBar: UiBottomBar(
        children: [
          if (isEmergency)
            UiButton(
              l.callEmergency,
              icon: Icons.call_rounded,
              variant: UiButtonVariant.danger,
              size: UiSize.lg,
              onPressed: () => UiUrl.open('tel:112'),
            )
          else
            UiCopyButton(
              summaryText,
              label: l.copyDoctorSummary,
              copiedLabel: l.copiedLabel,
              variant: UiButtonVariant.outline,
              size: UiSize.lg,
            ),
          UiButton(
            l.newCheck,
            icon: Icons.refresh_rounded,
            size: UiSize.lg,
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isEmergency) ...[
            UiAlert(
              cond.summary.of(lang),
              title: l.emergencyBannerTitle,
              status: UiStatus.danger,
              icon: Icons.emergency_rounded,
            ),
            const SizedBox(height: UiSpace.md),
          ],

          // Hero Result Card with 3D Anatomy Illustration
          UiCard(
            variant: UiCardVariant.elevated,
            padding: const EdgeInsets.all(UiSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnatomyVisualFrame(
                      assetPath: cond.image,
                      size: 88,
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
                            urgency: result.effectiveUrgency,
                            l10n: l,
                            size: UiSize.sm,
                          ),
                          const SizedBox(height: UiSpace.sm),
                          Text(
                            cond.name.of(lang),
                            style: context.text.headlineSmall,
                          ),
                          const SizedBox(height: UiSpace.xs),
                          Row(
                            children: [
                              Icon(
                                Icons.local_hospital_outlined,
                                size: 15,
                                color: colors.accent,
                              ),
                              const SizedBox(width: UiSpace.xs),
                              Expanded(
                                child: Text(
                                  cond.specialist.of(lang),
                                  style: context.text.labelMedium?.copyWith(
                                    color: colors.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (result.escalatedByContext) ...[
                  const SizedBox(height: UiSpace.md),
                  UiAlert(
                    l.escalatedNote,
                    status: UiStatus.warning,
                    icon: Icons.info_outline_rounded,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: UiSpace.lg),

          // Why Kaya suggested this (explainability path)
          if (result.steps.isNotEmpty) ...[
            UiSection(
              title: l.matchedBecause,
              child: UiSurface(
                border: true,
                padding: const EdgeInsets.all(UiSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiChipGroup(
                      children: [
                        UiChip(
                          '${result.region.name.of(lang)} › ${result.subPart.name.of(lang)}',
                          icon: Icons.place_outlined,
                          variant: UiChipVariant.soft,
                          status: UiStatus.accent,
                        ),
                        if (result.intensity != null)
                          UiChip(
                            result.painScore != null
                                ? '${_intensityLabel(result.intensity!, l)} (${result.painScore}/10)'
                                : _intensityLabel(result.intensity!, l),
                            icon: Icons.speed_rounded,
                            variant: UiChipVariant.soft,
                            status: result.intensity == PainIntensity.severe
                                ? UiStatus.warning
                                : UiStatus.neutral,
                          ),
                        if (result.duration != null)
                          UiChip(
                            _durationLabel(result.duration!, l),
                            icon: Icons.schedule_rounded,
                            variant: UiChipVariant.soft,
                          ),
                        if (result.onset != null)
                          UiChip(
                            _onsetLabel(result.onset!, l),
                            icon: Icons.timelapse_rounded,
                            variant: UiChipVariant.soft,
                          ),
                        if (result.character != null)
                          UiChip(
                            _characterLabel(result.character!, l),
                            icon: Icons.bolt_rounded,
                            variant: UiChipVariant.soft,
                          ),
                        for (final mod in result.modifiers)
                          UiChip(
                            _modifierLabel(mod, l),
                            icon: Icons.add_alert_rounded,
                            variant: UiChipVariant.soft,
                            status: UiStatus.warning,
                          ),
                      ],
                    ),
                    const SizedBox(height: UiSpace.sm),
                    for (final step in result.steps)
                      Padding(
                        padding: const EdgeInsets.only(top: UiSpace.xs),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              step.isRedFlag
                                  ? Icons.warning_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 16,
                              color: step.isRedFlag
                                  ? colors.danger
                                  : colors.accent,
                            ),
                            const SizedBox(width: UiSpace.sm),
                            Expanded(
                              child: Text(
                                step.answerLabel.of(lang),
                                style: context.text.bodySmall?.copyWith(
                                  color: colors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: UiSpace.lg),
          ],

          // About & Causes
          UiSection(
            title: l.whatItIs,
            child: UiSurface(
              border: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cond.summary.of(lang), style: context.text.bodyMedium),
                  const SizedBox(height: UiSpace.md),
                  Text(
                    l.whyItHappens,
                    style: context.text.labelLarge?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: UiSpace.xs),
                  Text(
                    cond.whyItHappens.of(lang),
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: UiSpace.lg),

          // Common Signs
          UiSection(
            title: l.typicalSymptoms,
            child: UiSurface(
              border: true,
              child: _BulletList(
                items: cond.typicalSymptoms.of(lang),
                icon: Icons.circle,
                iconSize: 7,
                iconColor: colors.accent,
              ),
            ),
          ),
          const SizedBox(height: UiSpace.lg),

          // Commonly Used Medicines
          MedicinesSection(
            medicines: cond.medicines,
            lang: lang,
            l10n: l,
          ),
          const SizedBox(height: UiSpace.lg),

          // Homemade Remedies
          HomeRemediesSection(
            remedies: cond.homeRemedies,
            lang: lang,
            l10n: l,
            isEmergency: isEmergency,
          ),
          const SizedBox(height: UiSpace.lg),

          // Safe Home Care
          UiSection(
            title: l.homeCareTitle,
            child: UiSurface(
              tone: isEmergency ? UiStatus.danger : UiStatus.success,
              border: true,
              child: _BulletList(
                items: cond.homeCare.of(lang),
                icon: isEmergency
                    ? Icons.priority_high_rounded
                    : Icons.check_rounded,
                iconSize: 18,
                iconColor: isEmergency ? colors.danger : colors.success,
              ),
            ),
          ),
          const SizedBox(height: UiSpace.lg),

          // Warning Signs
          UiSection(
            title: l.seekCareTitle,
            child: UiSurface(
              tone: UiStatus.warning,
              border: true,
              child: _BulletList(
                items: cond.seekCareIf.of(lang),
                icon: Icons.warning_amber_rounded,
                iconSize: 18,
                iconColor: colors.warning,
              ),
            ),
          ),

          // Differential Alternatives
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
                      leading: AnatomyVisualFrame(
                        assetPath: alt.image,
                        size: 40,
                        radius: UiRadius.sm,
                        padding: 2,
                      ),
                      chevron: true,
                      onTap: () => Navigator.of(context).push(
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
            icon: Icons.info_outline_rounded,
          ),
          const SizedBox(height: UiSpace.md),
        ],
      ),
    );
  }

  static String _intensityLabel(PainIntensity p, KayaL10n l) => switch (p) {
        PainIntensity.mild => l.mild,
        PainIntensity.moderate => l.moderate,
        PainIntensity.severe => l.severe,
      };

  static String _durationLabel(SymptomDuration d, KayaL10n l) => switch (d) {
        SymptomDuration.hours => l.durHours,
        SymptomDuration.fewDays => l.durFewDays,
        SymptomDuration.oneToTwoWeeks => l.durWeeks,
        SymptomDuration.overTwoWeeks => l.durChronic,
      };

  static String _onsetLabel(SymptomOnset o, KayaL10n l) => switch (o) {
        SymptomOnset.sudden => l.onsetSudden,
        SymptomOnset.gradual => l.onsetGradual,
        SymptomOnset.episodic => l.onsetEpisodic,
        SymptomOnset.afterStrain => l.onsetAfterStrain,
      };

  static String _characterLabel(SymptomCharacter c, KayaL10n l) => switch (c) {
        SymptomCharacter.sharp => l.charSharp,
        SymptomCharacter.dullPressure => l.charDull,
        SymptomCharacter.burningThrobbing => l.charBurning,
        SymptomCharacter.stiffNumb => l.charStiff,
      };

  static String _modifierLabel(ClinicalModifier m, KayaL10n l) => switch (m) {
        ClinicalModifier.worseMovement => l.modMovement,
        ClinicalModifier.worseBreathing => l.modBreathing,
        ClinicalModifier.mealRelated => l.modMeals,
        ClinicalModifier.feverChills => l.modFever,
        ClinicalModifier.nausea => l.modNausea,
        ClinicalModifier.dizziness => l.modDizzy,
        ClinicalModifier.radiating => l.modRadiating,
      };
}

class _BulletList extends StatelessWidget {
  const _BulletList({
    required this.items,
    required this.icon,
    required this.iconSize,
    required this.iconColor,
  });

  final List<String> items;
  final IconData icon;
  final double iconSize;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: iconSize < 12 ? 7 : 2),
                child: Icon(icon, size: iconSize, color: iconColor),
              ),
              const SizedBox(width: UiSpace.sm),
              Expanded(
                child: Text(items[i], style: context.text.bodyMedium),
              ),
            ],
          ),
          if (i < items.length - 1) const SizedBox(height: UiSpace.sm),
        ],
      ],
    );
  }
}
