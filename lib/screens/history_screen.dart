import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../l10n/kaya_l10n.dart';
import '../widgets/kaya_helpers.dart';
import 'result_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    super.key,
    required this.services,
    required this.onStartCheck,
  });

  final KayaServices services;
  final VoidCallback onStartCheck;

  @override
  Widget build(BuildContext context) {
    final lang = services.locale.lang;
    final l = KayaL10n(lang);
    final colors = context.colors;

    return ListenableBuilder(
      listenable: services.history,
      builder: (context, _) {
        final entries = services.history.items;
        if (entries.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(UiSpace.xl),
              child: UiEmptyState(
                title: l.historyEmptyTitle,
                message: l.historyEmptyBody,
                icon: Icons.history_rounded,
                action: UiButton(
                  l.startFirstCheck,
                  icon: Icons.accessibility_new_rounded,
                  onPressed: onStartCheck,
                ),
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            UiSpace.page,
            UiSpace.md,
            UiSpace.page,
            UiSpace.xxl,
          ),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: UiSpace.sm),
          itemBuilder: (context, i) {
            final saved = entries[i];
            final hydrated = services.kb.hydrateSavedCheck(saved);
            if (hydrated == null) return const SizedBox.shrink();
            final isEmergency =
                hydrated.effectiveUrgency.wire == 'emergency';

            return UiCard(
              variant: UiCardVariant.outlined,
              padding: const EdgeInsets.all(UiSpace.md),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ResultScreen(
                    services: services,
                    result: hydrated,
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnatomyVisualFrame(
                    assetPath: hydrated.condition.image,
                    size: 56,
                    radius: UiRadius.md,
                    padding: 3,
                    transparentAsset: isEmergency,
                    tintStatus: isEmergency ? UiStatus.danger : null,
                  ),
                  const SizedBox(width: UiSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${hydrated.region.name.of(lang)} › ${hydrated.subPart.name.of(lang)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.labelSmall?.copyWith(
                                  color: colors.textSubtle,
                                ),
                              ),
                            ),
                            Text(
                              UiFormat.relativeTime(saved.timestamp),
                              style: context.text.labelSmall?.copyWith(
                                color: colors.textSubtle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: UiSpace.xs),
                        Text(
                          hydrated.condition.name.of(lang),
                          style: context.text.titleSmall,
                        ),
                        const SizedBox(height: UiSpace.sm),
                        Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: UrgencyBadge(
                                  urgency: hydrated.effectiveUrgency,
                                  l10n: l,
                                  size: UiSize.sm,
                                ),
                              ),
                            ),
                            UiIconButton(
                              Icons.delete_outline_rounded,
                              tooltip: l.deleteCheck,
                              size: UiSize.sm,
                              onPressed: () =>
                                  services.history.removeById(saved.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
