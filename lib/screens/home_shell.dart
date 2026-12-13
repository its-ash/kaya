import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../l10n/kaya_l10n.dart';
import '../widgets/kaya_helpers.dart';
import 'body_explorer_screen.dart';
import 'guide_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.services});

  final KayaServices services;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(services: widget.services),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.services.locale.lang;
    final l = KayaL10n(lang);

    return ListenableBuilder(
      listenable: widget.services.history,
      builder: (context, _) {
        final historyCount = widget.services.history.items.length;
        final items = [
          UiNavItem(
            Icons.accessibility_new_outlined,
            l.tabCheck,
            selectedIcon: Icons.accessibility_new_rounded,
          ),
          UiNavItem(
            Icons.history_outlined,
            l.tabHistory,
            selectedIcon: Icons.history_rounded,
            badge: historyCount > 0 ? historyCount : null,
          ),
          UiNavItem(
            Icons.menu_book_outlined,
            l.tabGuide,
            selectedIcon: Icons.menu_book_rounded,
          ),
        ];

        final pageTitle = switch (_tabIndex) {
          1 => l.historyTitle,
          2 => l.guideTitle,
          _ => l.appName,
        };

        return UiShell(
          items: items,
          index: _tabIndex,
          onChanged: (i) => setState(() => _tabIndex = i),
          appBar: UiAppBar(
            title: pageTitle,
            back: false,
            actions: [
              UiChip(
                lang.toggled.shortLabel,
                icon: Icons.translate_rounded,
                variant: UiChipVariant.soft,
                status: UiStatus.accent,
                size: UiSize.sm,
                onTap: () => widget.services.locale.toggle(),
              ),
              const SizedBox(width: UiSpace.xs),
              UiIconButton(
                Icons.settings_outlined,
                tooltip: l.settings,
                onPressed: _openSettings,
              ),
              const SizedBox(width: UiSpace.xs),
            ],
          ),
          pages: [
            BodyExplorerScreen(
              services: widget.services,
              onOpenSearch: () => setState(() => _tabIndex = 2),
            ),
            HistoryScreen(
              services: widget.services,
              onStartCheck: () => setState(() => _tabIndex = 0),
            ),
            GuideScreen(services: widget.services),
          ],
        );
      },
    );
  }
}
