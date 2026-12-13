import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:theme/theme.dart';

import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';
import '../widgets/interactive_body_map.dart';
import '../widgets/kaya_helpers.dart';
import 'triage_flow_screen.dart';

class BodyExplorerScreen extends StatefulWidget {
  const BodyExplorerScreen({
    super.key,
    required this.services,
    required this.onOpenSearch,
  });

  final KayaServices services;
  final VoidCallback onOpenSearch;

  @override
  State<BodyExplorerScreen> createState() => _BodyExplorerScreenState();
}

class _BodyExplorerScreenState extends State<BodyExplorerScreen> {
  BodyView _view = BodyView.front;
  BodyRegion? _selectedRegion;
  bool _showDetailLens = false;
  Timer? _lensTimer;

  @override
  void dispose() {
    _lensTimer?.cancel();
    super.dispose();
  }

  void _selectRegion(BodyRegion region) {
    _lensTimer?.cancel();
    // Auto-flip to Back view if user picked Back from quick chips while on Front
    var nextView = _view;
    if (!region.isWholeBody && !region.supportsView(_view)) {
      nextView = region.supportsView(BodyView.back)
          ? BodyView.back
          : BodyView.front;
    }

    setState(() {
      _view = nextView;
      _selectedRegion = region;
      _showDetailLens = region.isWholeBody;
    });

    // Let the smooth 3D body Matrix4 zoom complete, then cross-fade into the
    // detailed internal regional anatomy lens.
    if (!region.isWholeBody) {
      _lensTimer = Timer(const Duration(milliseconds: 440), () {
        if (!mounted || _selectedRegion?.id != region.id) return;
        setState(() => _showDetailLens = true);
      });
    }
  }

  void _resetZoom() {
    _lensTimer?.cancel();
    HapticFeedback.lightImpact();
    setState(() {
      _selectedRegion = null;
      _showDetailLens = false;
    });
  }

  void _openTriage(BodyRegion region, BodySubPart subPart) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TriageFlowScreen(
          services: widget.services,
          region: region,
          subPart: subPart,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.services.locale.lang;
    final l = KayaL10n(lang);
    final colors = context.colors;
    final kb = widget.services.kb;
    final selected = _selectedRegion;

    return PopScope(
      canPop: selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && selected != null) {
          _resetZoom();
        }
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          UiSpace.page,
          UiSpace.sm,
          UiSpace.page,
          UiSpace.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top bar: Search pill or Zoom Breadcrumbs
            if (selected == null) ...[
              _SearchPromptBar(
                hint: l.searchBodyHint,
                onTap: widget.onOpenSearch,
              ),
              const SizedBox(height: UiSpace.sm),
              Row(
                children: [
                  UiSegmentedControl<BodyView>(
                    [
                      UiSegment(
                        BodyView.front,
                        label: l.frontView,
                        icon: Icons.person_outline_rounded,
                      ),
                      UiSegment(
                        BodyView.back,
                        label: l.backView,
                        icon: Icons.accessibility_new_rounded,
                      ),
                    ],
                    value: _view,
                    size: UiSize.sm,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _view = v);
                    },
                  ),
                  const SizedBox(width: UiSpace.sm),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: UiChip(
                        l.wholeBodyShort,
                        icon: Icons.thermostat_rounded,
                        variant: UiChipVariant.soft,
                        status: UiStatus.accent,
                        size: UiSize.md,
                        onTap: () => _selectRegion(kb.wholeBodyRegion),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: UiBreadcrumbs(
                      [l.bodyBreadcrumb, selected.name.of(lang)],
                      onTap: (idx) {
                        if (idx == 0) _resetZoom();
                      },
                    ),
                  ),
                  UiButton(
                    l.resetZoom,
                    icon: Icons.zoom_out_map_rounded,
                    variant: UiButtonVariant.soft,
                    size: UiSize.sm,
                    onPressed: _resetZoom,
                  ),
                ],
              ),
            ],
            const SizedBox(height: UiSpace.sm),

            // Interactive Zoomable 3D Body / Regional Anatomy Stage
            Expanded(
              flex: selected == null ? 6 : 5,
              child: InteractiveBodyMap(
                kb: kb,
                lang: lang,
                view: _view,
                selectedRegion: selected,
                showDetailLens: _showDetailLens,
                onSelectRegion: _selectRegion,
                onSelectSubPart: (sp) {
                  if (selected != null) _openTriage(selected, sp);
                },
                onToggleLens: () {
                  HapticFeedback.selectionClick();
                  setState(() => _showDetailLens = !_showDetailLens);
                },
              ),
            ),

            const SizedBox(height: UiSpace.sm),

            // Bottom contextual panel: quick region chips OR zoomed sub-part picker
            if (selected == null) ...[
              Row(
                children: [
                  Icon(
                    Icons.touch_app_rounded,
                    size: 16,
                    color: colors.accent,
                  ),
                  const SizedBox(width: UiSpace.xs),
                  Expanded(
                    child: Text(
                      l.tapBodyHint,
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: UiSpace.xs),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kb.regions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: UiSpace.xs),
                  itemBuilder: (context, i) {
                    final r = kb.regions[i];
                    return UiChip(
                      r.name.of(lang),
                      variant: UiChipVariant.outline,
                      size: UiSize.md,
                      onTap: () => _selectRegion(r),
                    );
                  },
                ),
              ),
            ] else ...[
              Text(
                l.zoomInstruction,
                style: context.text.labelMedium?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: UiSpace.xs),
              Expanded(
                flex: 4,
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: UiSpace.xs),
                  itemCount: selected.subParts.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: UiSpace.xs),
                  itemBuilder: (context, i) {
                    final sp = selected.subParts[i];
                    return _SubPartRowCard(
                      subPart: sp,
                      lang: lang,
                      onTap: () => _openTriage(selected, sp),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchPromptBar extends StatelessWidget {
  const _SearchPromptBar({required this.hint, required this.onTap});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(UiRadius.full),
      child: InkWell(
        borderRadius: BorderRadius.circular(UiRadius.full),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: UiSpace.lg,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(UiRadius.full),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 20, color: colors.textSubtle),
              const SizedBox(width: UiSpace.sm),
              Expanded(
                child: Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium?.copyWith(
                    color: colors.textSubtle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubPartRowCard extends StatelessWidget {
  const _SubPartRowCard({
    required this.subPart,
    required this.lang,
    required this.onTap,
  });

  final BodySubPart subPart;
  final AppLang lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(UiRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(UiRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: UiSpace.md,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(UiRadius.lg),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              AnatomyVisualFrame(
                assetPath: subPart.symptomImage,
                size: 46,
                radius: UiRadius.md,
                padding: 3,
                transparentAsset: true,
              ),
              const SizedBox(width: UiSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subPart.name.of(lang),
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subPart.hint.of(lang),
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: colors.textSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
