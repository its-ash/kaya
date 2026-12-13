import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:theme/theme.dart';

import '../engine/knowledge_base.dart';
import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';

/// Interactive front/back 3D human body with calibrated tap detection,
/// smooth animated Matrix4 zoom-in, and detailed regional anatomy lens.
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
  });

  final KnowledgeBase kb;
  final AppLang lang;
  final BodyView view;
  final BodyRegion? selectedRegion;
  final bool showDetailLens;
  final ValueChanged<BodyRegion> onSelectRegion;
  final ValueChanged<BodySubPart> onSelectSubPart;
  final VoidCallback onToggleLens;

  @override
  State<InteractiveBodyMap> createState() => _InteractiveBodyMapState();
}

class _InteractiveBodyMapState extends State<InteractiveBodyMap>
    with TickerProviderStateMixin {
  static const double _bodyAspect = 848 / 1264;

  final TransformationController _transformCtrl = TransformationController();
  late final AnimationController _zoomAnim;
  late final AnimationController _pulseAnim;

  Animation<Matrix4>? _matrixAnim;
  Size _viewportSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _zoomAnim = AnimationController(
      vsync: this,
      duration: UiMotion.slow,
    )..addListener(() {
        final anim = _matrixAnim;
        if (anim != null) {
          _transformCtrl.value = anim.value;
        }
      });

    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant InteractiveBodyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRegion?.id != widget.selectedRegion?.id ||
        oldWidget.view != widget.view) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _animateToSelection();
      });
    }
  }

  @override
  void dispose() {
    _zoomAnim.dispose();
    _pulseAnim.dispose();
    _transformCtrl.dispose();
    super.dispose();
  }

  void _animateToSelection() {
    if (_viewportSize.isEmpty) return;
    final region = widget.selectedRegion;
    final target = (region == null || region.isWholeBody)
        ? Matrix4.identity()
        : _matrixForRegion(region, _viewportSize);

    final duration = context.motion(const Duration(milliseconds: 420));
    if (duration == Duration.zero) {
      _zoomAnim.stop();
      _transformCtrl.value = target;
      return;
    }

    _zoomAnim.duration = duration;
    _matrixAnim = Matrix4Tween(
      begin: _transformCtrl.value.clone(),
      end: target,
    ).animate(CurvedAnimation(
      parent: _zoomAnim,
      curve: UiMotion.emphasized,
    ));
    _zoomAnim.forward(from: 0);
  }

  Matrix4 _matrixForRegion(BodyRegion region, Size viewport) {
    final stageRect = _fittedBodyRect(viewport);
    final scale = region.zoomScale.clamp(1.6, 3.4);
    final focusX = stageRect.left + stageRect.width * region.zoomCenter.x;
    final focusY = stageRect.top + stageRect.height * region.zoomCenter.y;
    var tx = viewport.width / 2 - focusX * scale;
    var ty = viewport.height / 2 - focusY * scale;

    // Clamp translation so body stays cleanly framed inside viewport.
    final minTx = viewport.width - viewport.width * scale;
    final minTy = viewport.height - viewport.height * scale;
    tx = tx.clamp(minTx, 0.0);
    ty = ty.clamp(minTy, 0.0);

    return Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  Rect _fittedBodyRect(Size viewport) {
    const padV = 12.0;
    const padH = 12.0;
    final availW = math.max(1.0, viewport.width - padH * 2);
    final availH = math.max(1.0, viewport.height - padV * 2);

    double drawW;
    double drawH;
    if (availW / availH > _bodyAspect) {
      drawH = availH;
      drawW = drawH * _bodyAspect;
    } else {
      drawW = availW;
      drawH = drawW / _bodyAspect;
    }
    final left = (viewport.width - drawW) / 2;
    final top = (viewport.height - drawH) / 2;
    return Rect.fromLTWH(left, top, drawW, drawH);
  }

  void _handleBodyTap(TapUpDetails details, Size viewport) {
    if (widget.selectedRegion != null) return;
    final scenePoint = _transformCtrl.toScene(details.localPosition);
    final bodyRect = _fittedBodyRect(viewport);
    final nx = (scenePoint.dx - bodyRect.left) / bodyRect.width;
    final ny = (scenePoint.dy - bodyRect.top) / bodyRect.height;
    if (nx < 0 || nx > 1 || ny < 0 || ny > 1) return;

    final hit = widget.kb.regionAtPoint(widget.view, nx, ny);
    if (hit != null) {
      HapticFeedback.selectionClick();
      widget.onSelectRegion(hit);
    }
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
          radius: 0.92,
          colors: context.isDark
              ? [
                  colors.accent.withValues(alpha: 0.14),
                  colors.surface,
                ]
              : [
                  colors.background,
                  colors.surface,
                ],
        ),
        borderRadius: BorderRadius.circular(UiRadius.xl),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Layer 1: Zoomable Full 3D Human Body
          AnimatedOpacity(
            duration: context.motion(UiMotion.normal),
            opacity: showingDetail ? 0.0 : 1.0,
            child: IgnorePointer(
              ignoring: showingDetail,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = constraints.biggest;
                  if (_viewportSize != size) {
                    _viewportSize = size;
                    if (selected != null && !selected.isWholeBody) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _animateToSelection();
                      });
                    }
                  }
                  final bodyRect = _fittedBodyRect(size);
                  final regions = widget.kb.regionsForView(widget.view);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => _handleBodyTap(d, size),
                    child: InteractiveViewer(
                      transformationController: _transformCtrl,
                      minScale: 1.0,
                      maxScale: 3.6,
                      panEnabled: selected != null,
                      scaleEnabled: selected != null,
                      boundaryMargin: const EdgeInsets.all(24),
                      child: SizedBox(
                        width: size.width,
                        height: size.height,
                        child: Stack(
                          children: [
                            // Subtle architectural center scan guide line
                            Positioned(
                              left: bodyRect.center.dx - 0.5,
                              top: bodyRect.top + 8,
                              bottom: size.height - bodyRect.bottom + 8,
                              child: Container(
                                width: 1,
                                color: colors.accent.withValues(alpha: 0.08),
                              ),
                            ),
                            // 3D Human Body Illustration (Front or Back)
                            Positioned.fromRect(
                              rect: bodyRect,
                              child: AnimatedSwitcher(
                                duration: context.motion(UiMotion.normal),
                                child: Image.asset(
                                  widget.view == BodyView.front
                                      ? 'assets/images/body/body_front.webp'
                                      : 'assets/images/body/body_back.webp',
                                  key: ValueKey(widget.view),
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                ),
                              ),
                            ),
                            // Full-body pulsing hotspot pins (when zoomed out)
                            if (selected == null)
                              for (final r in regions)
                                if (r.pinFor(widget.view) != null)
                                  _BodyPinMarker(
                                    key: ValueKey('pin_${widget.view}_${r.id}'),
                                    left: bodyRect.left +
                                        bodyRect.width *
                                            r.pinFor(widget.view)!.x,
                                    top: bodyRect.top +
                                        bodyRect.height *
                                            r.pinFor(widget.view)!.y,
                                    label: r.name.of(widget.lang),
                                    pulse: _pulseAnim,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      widget.onSelectRegion(r);
                                    },
                                  ),
                            // Sub-part pins directly on zoomed body (when zoomed in & body lens active)
                            if (selected != null && !selected.isWholeBody)
                              for (final sp in selected.subParts)
                                _SubPartTargetPin(
                                  key: ValueKey('body_sp_${sp.id}'),
                                  left: bodyRect.left +
                                      bodyRect.width * sp.bodyPin.x,
                                  top: bodyRect.top +
                                      bodyRect.height * sp.bodyPin.y,
                                  label: sp.name.of(widget.lang),
                                  compact: true,
                                  pulse: _pulseAnim,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    widget.onSelectSubPart(sp);
                                  },
                                ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Layer 2: Ultra-Detailed Zoomed Regional 3D Anatomy Close-Up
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

          // Top-right Lens Switcher when zoomed into an anatomical body region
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
      // Clean bright porcelain stage so internal glowing 3D organs pop vividly
      color: context.isDark ? const Color(0xFFF4F7FB) : colors.background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = math.min(constraints.maxWidth, constraints.maxHeight);
          final leftOff = (constraints.maxWidth - side) / 2;
          final topOff = (constraints.maxHeight - side) / 2;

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
                  filterQuality: FilterQuality.high,
                ),
              ),
              // Soft bottom vignette for crisp chip legibility
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 44,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0.86),
                        ],
                      ),
                    ),
                  ),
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
                  compact: false,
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

class _BodyPinMarker extends StatelessWidget {
  const _BodyPinMarker({
    super.key,
    required this.left,
    required this.top,
    required this.label,
    required this.pulse,
    required this.onTap,
  });

  final double left;
  final double top;
  final String label;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const hitSize = 44.0;

    return Positioned(
      left: left - hitSize / 2,
      top: top - hitSize / 2,
      width: hitSize,
      height: hitSize,
      child: Semantics(
        button: true,
        label: label,
        child: Tooltip(
          message: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Center(
              child: AnimatedBuilder(
                animation: pulse,
                builder: (context, child) {
                  final v = pulse.value;
                  final ringScale = 1.0 + v * 1.15;
                  final ringOpacity = (1.0 - v) * 0.45;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.scale(
                        scale: ringScale,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.accent.withValues(alpha: ringOpacity),
                          ),
                        ),
                      ),
                      child!,
                    ],
                  );
                },
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.accent,
                    border: Border.all(
                      color: Colors.white,
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colors.accent.withValues(alpha: 0.42),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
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
    required this.compact,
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
  final bool compact;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pinRadius = compact ? 10.0 : 12.0;

    final dot = AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final v = pulse.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.scale(
              scale: 1.0 + v * 0.9,
              child: Container(
                width: compact ? 12 : 20,
                height: compact ? 12 : 20,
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
        width: compact ? 10 : 16,
        height: compact ? 10 : 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.danger,
          border: Border.all(
            color: Colors.white,
            width: compact ? 1.5 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.danger.withValues(alpha: 0.45),
              blurRadius: 8,
            ),
          ],
        ),
      ),
    );

    final pill = Container(
      constraints: const BoxConstraints(maxWidth: 124),
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: const Color(0xE81F1F1F),
        borderRadius: BorderRadius.circular(UiRadius.full),
        boxShadow: context.shadowSm,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.labelSmall?.copyWith(
          color: Colors.white,
        ),
      ),
    );

    final rowChildren = compact
        ? <Widget>[dot]
        : alignLeftOfDot
            ? <Widget>[pill, const SizedBox(width: 5), dot]
            : <Widget>[dot, const SizedBox(width: 5), pill];

    return Positioned(
      left: (!compact && alignLeftOfDot && stageWidth != null)
          ? null
          : (left - pinRadius).clamp(4.0, double.infinity),
      right: (!compact && alignLeftOfDot && stageWidth != null)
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
        ? l.t('Body Zoom', 'शरीर ज़ूम')
        : l.t('Anatomy View', 'आंतरिक दृश्य');
    final icon = showDetailLens
        ? Icons.accessibility_new_rounded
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
