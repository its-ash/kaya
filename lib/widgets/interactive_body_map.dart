import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:theme/theme.dart';

import '../engine/knowledge_base.dart';
import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';
import 'body_3d_stage.dart';

/// Interactive 360° rotatable 3D human body stage + detailed regional anatomy close-up lens.
class InteractiveBodyMap extends StatefulWidget {
  const InteractiveBodyMap({
    super.key,
    required this.kb,
    required this.lang,
    required this.view,
    required this.selectedRegion,
    required this.showDetailLens,
    required this.onSelectRegion,
    required this.onSelectSubPart,
    required this.onToggleLens,
    this.onViewChanged,
  });

  final KnowledgeBase kb;
  final AppLang lang;
  final BodyView view;
  final BodyRegion? selectedRegion;
  final bool showDetailLens;
  final ValueChanged<BodyRegion> onSelectRegion;
  final ValueChanged<BodySubPart> onSelectSubPart;
  final VoidCallback onToggleLens;
  final ValueChanged<BodyView>? onViewChanged;

  @override
  State<InteractiveBodyMap> createState() => _InteractiveBodyMapState();
}

class _InteractiveBodyMapState extends State<InteractiveBodyMap>
    with SingleTickerProviderStateMixin {
  final GlobalKey<Body3DStageState> _stageKey = GlobalKey<Body3DStageState>();
  late final AnimationController _pulseAnim;
  bool _xrayMode = false;

  @override
  void initState() {
    super.initState();
    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant InteractiveBodyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view != widget.view) {
      _stageKey.currentState?.rotateToAngleDegrees(
        widget.view == BodyView.front ? 0 : 180,
      );
    }
  }

  @override
  void dispose() {
    _pulseAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = widget.selectedRegion;
    final showingDetail =
        selected != null && (selected.isWholeBody || widget.showDetailLens);

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.05),
          radius: 0.94,
          colors: context.isDark
              ? [colors.accent.withValues(alpha: 0.14), colors.surface]
              : [colors.background, colors.surface],
        ),
        borderRadius: BorderRadius.circular(UiRadius.xl),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Layer 1: 120 Hz 360° Rotatable Volumetric 3D Human Body + X-Ray Organs
          AnimatedOpacity(
            duration: context.motion(UiMotion.normal),
            opacity: showingDetail ? 0.0 : 1.0,
            child: IgnorePointer(
              ignoring: showingDetail,
              child: Body3DStage(
                key: _stageKey,
                kb: widget.kb,
                lang: widget.lang,
                selectedRegion: selected,
                xrayMode: _xrayMode,
                onSelectRegion: widget.onSelectRegion,
                onSelectSubPart: widget.onSelectSubPart,
                onToggleXray: () => setState(() => _xrayMode = !_xrayMode),
                onViewChanged: widget.onViewChanged,
              ),
            ),
          ),

          // Layer 2: High-Resolution Regional Anatomy Close-Up Lens
          if (selected != null)
            AnimatedOpacity(
              duration: context.motion(UiMotion.slow),
              curve: UiMotion.emphasized,
              opacity: showingDetail ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !showingDetail,
                child: _RegionDetailStage(
                  region: selected,
                  lang: widget.lang,
                  pulse: _pulseAnim,
                  onSelectSubPart: (sp) {
                    HapticFeedback.selectionClick();
                    widget.onSelectSubPart(sp);
                  },
                ),
              ),
            ),

          // Top-right Lens Switcher between 3D Rotatable Zoom & HD Regional Close-Up
          if (selected != null && !selected.isWholeBody)
            Positioned(
              top: UiSpace.sm,
              right: UiSpace.sm,
              child: _LensToggleChip(
                showDetailLens: widget.showDetailLens,
                lang: widget.lang,
                onTap: widget.onToggleLens,
              ),
            ),
        ],
      ),
    );
  }
}

class _RegionDetailStage extends StatelessWidget {
  const _RegionDetailStage({
    required this.region,
    required this.lang,
    required this.pulse,
    required this.onSelectSubPart,
  });

  final BodyRegion region;
  final AppLang lang;
  final Animation<double> pulse;
  final ValueChanged<BodySubPart> onSelectSubPart;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      color: context.isDark ? const Color(0xFFF4F7FB) : colors.background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = math.min(constraints.maxWidth, constraints.maxHeight);
          final leftOff = (constraints.maxWidth - side) / 2;
          final topOff = (constraints.maxHeight - side) / 2;
          final decodePx = (side * MediaQuery.devicePixelRatioOf(context)).round().clamp(256, 1200);

          return Stack(
            children: [
              Positioned(
                left: leftOff,
                top: topOff,
                width: side,
                height: side,
                child: Image.asset(
                  region.image,
                  fit: BoxFit.contain,
                  cacheWidth: decodePx,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              for (final sp in region.subParts)
                _SubPartTargetPin(
                  key: ValueKey('detail_sp_${sp.id}'),
                  left: leftOff + side * sp.regionPin.x,
                  top: topOff + side * sp.regionPin.y,
                  stageWidth: constraints.maxWidth,
                  alignLeftOfDot: sp.regionPin.x > 0.54,
                  label: sp.name.of(lang),
                  pulse: pulse,
                  onTap: () => onSelectSubPart(sp),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SubPartTargetPin extends StatelessWidget {
  const _SubPartTargetPin({
    super.key,
    required this.left,
    required this.top,
    required this.label,
    required this.pulse,
    required this.onTap,
    this.stageWidth,
    this.alignLeftOfDot = false,
  });

  final double left;
  final double top;
  final double? stageWidth;
  final bool alignLeftOfDot;
  final String label;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const pinRadius = 12.0;

    final dot = AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final v = pulse.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.scale(
              scale: 1.0 + v * 0.85,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.danger.withValues(alpha: (1.0 - v) * 0.35),
                ),
              ),
            ),
            child!,
          ],
        );
      },
      child: Container(
        width: 15,
        height: 15,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.danger,
          border: Border.all(color: Colors.white, width: 2.2),
        ),
      ),
    );

    final pill = Container(
      constraints: const BoxConstraints(maxWidth: 128),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xE81F1F1F),
        borderRadius: BorderRadius.circular(UiRadius.full),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.labelSmall?.copyWith(color: Colors.white),
      ),
    );

    final rowChildren = alignLeftOfDot
        ? <Widget>[pill, const SizedBox(width: 5), dot]
        : <Widget>[dot, const SizedBox(width: 5), pill];

    return Positioned(
      left: (alignLeftOfDot && stageWidth != null)
          ? null
          : (left - pinRadius).clamp(4.0, double.infinity),
      right: (alignLeftOfDot && stageWidth != null)
          ? (stageWidth! - left - pinRadius).clamp(4.0, double.infinity)
          : null,
      top: (top - pinRadius).clamp(4.0, double.infinity),
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: rowChildren,
          ),
        ),
      ),
    );
  }
}

class _LensToggleChip extends StatelessWidget {
  const _LensToggleChip({
    required this.showDetailLens,
    required this.lang,
    required this.onTap,
  });

  final bool showDetailLens;
  final AppLang lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = KayaL10n(lang);
    final label = showDetailLens
        ? l.t('3D Rotate', '3D घुमाएं')
        : l.t('Anatomy Lens', 'आंतरिक दृश्य');
    final icon = showDetailLens
        ? Icons.threed_rotation_rounded
        : Icons.biotech_rounded;

    return Material(
      color: const Color(0xDE1F1F1F),
      borderRadius: BorderRadius.circular(UiRadius.full),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(UiRadius.full),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: context.text.labelSmall?.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
