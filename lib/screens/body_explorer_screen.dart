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

  void _selectRegion(BodyRegion region) {
    var nextView = _view;
    if (!region.isWholeBody && !region.supportsView(_view)) {
      nextView = region.supportsView(BodyView.back)
          ? BodyView.back
          : BodyView.front;
    }

    // Keep the rotatable 3D zoomed model active first so users can spin and
    // explore all 3D sub-part pins around the region, with instant 1-tap toggle
    // to the HD Anatomy Lens (except whole_body which opens its visual panel).
    setState(() {
      _view = nextView;
      _selectedRegion = region;
      _showDetailLens = region.isWholeBody;
    });
  }

  void _resetZoom() {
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
            if (selected == null) ...[
              _SearchPromptBar(
                hint: l.searchBodyHint,
                onTap: widget.onOpenSearch,
              ),
              const SizedBox(height: UiSpace.sm),
              Row(
                children: [
                  Icon(Icons.swipe_rounded, size: 16, color: colors.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l.t(
                        'Drag to rotate 360° in 3D • Tap any part to zoom',
                        '3D में 360° घुमाने के लिए ड्रैग करें • ज़ूम करने हेतु टैप करें',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(color: colors.textMuted),
                    ),
                  ),
                  const SizedBox(width: UiSpace.xs),
                  UiChip(
                    l.wholeBodyShort,
                    icon: Icons.thermostat_rounded,
                    variant: UiChipVariant.soft,
                    status: UiStatus.accent,
                    size: UiSize.sm,
                    onTap: () => _selectRegion(kb.wholeBodyRegion),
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
                  UiStatusPill(
                    '${selected.subParts.length} ${l.subPartsCountSuffix}',
                    status: UiStatus.accent,
                  ),
                  const SizedBox(width: UiSpace.xs),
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

            // 360° Rotatable 3D Human Body / Regional Anatomy Stage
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
                onViewChanged: (v) {
                  if (_view != v && mounted) {
                    setState(() => _view = v);
                  }
                },
              ),
            ),

            const SizedBox(height: UiSpace.sm),

            // Bottom contextual panel: quick region chips OR granular sub-parts list
            if (selected == null) ...[
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kb.regions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: UiSpace.xs),
                  itemBuilder: (context, i) {
                    final r = kb.regions[i];
                    return UiChip(
                      '${r.name.of(lang)} (${r.subParts.length})',
                      variant: UiChipVariant.outline,
                      size: UiSize.md,
                      onTap: () => _selectRegion(r),
                    );
                  },
                ),
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${selected.subtitle.of(lang)} • ${l.zoomInstruction}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelMedium?.copyWith(color: colors.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: UiSpace.xs),
              Expanded(
                flex: 4,
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: UiSpace.xs),
                  itemCount: selected.subParts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: UiSpace.xs),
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
    final sideLabel = switch (subPart.view) {
      'back' => lang == AppLang.hi ? 'पीछे' : 'Posterior',
      'whole' => lang == AppLang.hi ? 'सामान्य' : 'Systemic',
      _ => lang == AppLang.hi ? 'आगे' : 'Anterior',
    };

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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            subPart.name.of(lang),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleSmall,
                          ),
                        ),
                        const SizedBox(width: 6),
                        UiStatusPill(sideLabel, status: UiStatus.neutral),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subPart.hint.of(lang),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(
                        color: colors.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: colors.textSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
