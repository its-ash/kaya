import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../l10n/kaya_l10n.dart';
import '../widgets/kaya_helpers.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.services});

  final KayaServices services;

  Future<void> _confirmClearHistory(BuildContext context, KayaL10n l) async {
    final ok = await UiDialog.confirm(
      context,
      title: l.clearHistoryConfirmTitle,
      message: l.clearHistoryConfirmBody,
      confirmLabel: l.clearAction,
      cancelLabel: l.cancel,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await services.history.clear();
    if (context.mounted) {
      context.showToast(l.historyCleared, status: UiStatus.success);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([services.locale, services.history]),
      builder: (context, _) {
        final lang = services.locale.lang;
        final l = KayaL10n(lang);

        return UiScaffold(
          appBar: UiAppBar(title: l.settings),
          scrollable: true,
          maxWidth: 720,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Language preference (EN / HI)
              UiListGroup(
                header: l.languageHeader,
                footer: l.languageSubtitle,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(UiSpace.md),
                    child: UiSegmentedControl<AppLang>(
                      const [
                        UiSegment(AppLang.en, label: 'English'),
                        UiSegment(AppLang.hi, label: 'हिन्दी'),
                      ],
                      value: lang,
                      expand: true,
                      onChanged: (next) => services.locale.setLang(next),
                    ),
                  ),
                ],
              ),
              const UiGap(UiSpace.lg),

              // Privacy & local check history
              UiListGroup(
                header: l.privacyHeader,
                children: [
                  UiListTile(
                    l.offlineNoticeTitle,
                    subtitle: l.offlineNoticeBody,
                    icon: Icons.verified_user_outlined,
                    iconStatus: UiStatus.success,
                    maxSubtitleLines: 3,
                  ),
                  UiListTile(
                    l.clearHistory,
                    icon: Icons.delete_sweep_outlined,
                    iconStatus: UiStatus.danger,
                    destructive: true,
                    enabled: !services.history.isEmpty,
                    value: '${services.history.items.length}',
                    onTap: services.history.isEmpty
                        ? null
                        : () => _confirmClearHistory(context, l),
                  ),
                ],
              ),
              const UiGap(UiSpace.lg),

              // Standard workspace sections in exact required order
              const UiAppearanceSection(),
              const UiGap(UiSpace.lg),
              const UiUpdateSection(storeId: 'kaya'),
              const UiGap(UiSpace.lg),
              const UiDeveloperSection(),
            ],
          ),
        );
      },
    );
  }
}
