import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';

/// Displays commonly used medicines with OTC / Doctor Rx / Hospital Only badges
/// and a prominent clinical safety reminder.
class MedicinesSection extends StatelessWidget {
  const MedicinesSection({
    super.key,
    required this.medicines,
    required this.lang,
    required this.l10n,
  });

  final List<MedicineInfo> medicines;
  final AppLang lang;
  final KayaL10n l10n;

  @override
  Widget build(BuildContext context) {
    if (medicines.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;

    return UiSection(
      title: l10n.medicinesTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < medicines.length; i++) ...[
            _MedicineCard(
              medicine: medicines[i],
              lang: lang,
              l10n: l10n,
            ),
            if (i < medicines.length - 1) const SizedBox(height: UiSpace.sm),
          ],
          const SizedBox(height: UiSpace.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.verified_user_outlined,
                  size: 15,
                  color: colors.textSubtle,
                ),
              ),
              const SizedBox(width: UiSpace.xs),
              Expanded(
                child: Text(
                  l10n.medicinesSafetyNote,
                  style: context.text.bodySmall?.copyWith(
                    color: colors.textSubtle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({
    required this.medicine,
    required this.lang,
    required this.l10n,
  });

  final MedicineInfo medicine;
  final AppLang lang;
  final KayaL10n l10n;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (status, badgeLabel, icon) = switch (medicine.type) {
      MedicineType.otc => (
          UiStatus.info,
          l10n.medTypeOtc,
          Icons.medication_outlined,
        ),
      MedicineType.prescription => (
          UiStatus.warning,
          l10n.medTypeRx,
          Icons.assignment_ind_outlined,
        ),
      MedicineType.emergency => (
          UiStatus.danger,
          l10n.medTypeEmergency,
          Icons.local_hospital_rounded,
        ),
    };

    return UiSurface(
      tone: medicine.type == MedicineType.emergency ? UiStatus.danger : null,
      border: true,
      padding: const EdgeInsets.all(UiSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UiIconBox(icon, status: status, size: 38),
          const SizedBox(width: UiSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: UiSpace.sm,
                  runSpacing: UiSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      medicine.name.of(lang),
                      style: context.text.titleSmall,
                    ),
                    UiStatusPill(
                      badgeLabel,
                      status: status,
                      size: UiSize.sm,
                    ),
                  ],
                ),
                const SizedBox(height: UiSpace.xs),
                Text(
                  medicine.purpose.of(lang),
                  style: context.text.bodySmall?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays practical, culturally familiar homemade remedies for a condition.
class HomeRemediesSection extends StatelessWidget {
  const HomeRemediesSection({
    super.key,
    required this.remedies,
    required this.lang,
    required this.l10n,
    this.isEmergency = false,
  });

  final List<HomeRemedy> remedies;
  final AppLang lang;
  final KayaL10n l10n;
  final bool isEmergency;

  @override
  Widget build(BuildContext context) {
    if (remedies.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    final tone = isEmergency ? UiStatus.danger : UiStatus.success;

    return UiSection(
      title: l10n.homeRemediesTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < remedies.length; i++) ...[
            UiSurface(
              tone: isEmergency ? UiStatus.danger : null,
              border: true,
              padding: const EdgeInsets.all(UiSpace.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiIconBox(
                    isEmergency
                        ? Icons.priority_high_rounded
                        : Icons.spa_outlined,
                    status: tone,
                    size: 38,
                  ),
                  const SizedBox(width: UiSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          remedies[i].title.of(lang),
                          style: context.text.titleSmall,
                        ),
                        const SizedBox(height: UiSpace.xs),
                        Text(
                          remedies[i].howTo.of(lang),
                          style: context.text.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (i < remedies.length - 1) const SizedBox(height: UiSpace.sm),
          ],
        ],
      ),
    );
  }
}
