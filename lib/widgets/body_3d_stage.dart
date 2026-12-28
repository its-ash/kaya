import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:theme/theme.dart';

import '../engine/knowledge_base.dart';
import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';

/// Immutable 3D camera state driving [Body3DPainter] via [ValueNotifier]
/// so 120 Hz drag rotation repaints ONLY the canvas without rebuilding widgets.
@immutable
class Body3DCamera {
  const Body3DCamera({
    this.yaw = 0.0,
    this.pitch = 0.06,
    this.zoom = 1.0,
    this.focusY = 0.0,
    this.focusX = 0.0,
  });

  /// Horizontal rotation in radians: 0 = Front, pi/2 = Right side, pi = Back, 3pi/2 = Left side.
  final double yaw;

  /// Vertical tilt in radians (-0.32 .. +0.32).
  final double pitch;

  /// Zoom factor (1.0 = full body, up to 3.4 = regional close-up).
  final double zoom;

  /// Model-space vertical center (-1.0 head .. +1.0 feet).
  final double focusY;

  /// Model-space horizontal center.
  final double focusX;

  int get yawDegrees => (((yaw * 180.0 / math.pi) % 360.0 + 360.0) % 360.0).round() % 360;

  BodyView get dominantView {
    final cosY = math.cos(yaw);
    return cosY >= 0 ? BodyView.front : BodyView.back;
  }

  Body3DCamera copyWith({
    double? yaw,
    double? pitch,
    double? zoom,
    double? focusY,
    double? focusX,
  }) {
    return Body3DCamera(
      yaw: yaw ?? this.yaw,
      pitch: pitch ?? this.pitch,
      zoom: zoom ?? this.zoom,
      focusY: focusY ?? this.focusY,
      focusX: focusX ?? this.focusX,
    );
  }
}

class _Vec3 {
  const _Vec3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;
}

enum _SegKind { skin, organ, bone }

class _Segment3D {
  const _Segment3D({
    required this.regionId,
    required this.a,
    required this.b,
    required this.rA,
    required this.rB,
    this.zScale = 0.82,
    this.kind = _SegKind.skin,
    this.organColor,
  });

  final String regionId;
  final _Vec3 a;
  final _Vec3 b;
  final double rA;
  final double rB;
  final double zScale;
  final _SegKind kind;
  final Color? organColor;
}

/// Canonical 3D articulated volumetric human anatomy mesh (model space: Y in -0.92..+0.95).
const List<_Segment3D> _kBodySegments = [
  // Head & Neck
  _Segment3D(regionId: 'head', a: _Vec3(0, -0.84, 0.01), b: _Vec3(0, -0.73, 0.01), rA: 0.105, rB: 0.092, zScale: 0.96),
  _Segment3D(regionId: 'head', a: _Vec3(0, -0.73, 0.02), b: _Vec3(0, -0.68, 0.03), rA: 0.082, rB: 0.068, zScale: 0.90),
  _Segment3D(regionId: 'neck', a: _Vec3(0, -0.67, 0.0), b: _Vec3(0, -0.58, 0.0), rA: 0.056, rB: 0.064, zScale: 0.90),

  // Thorax / Chest (Front) & Upper Back (Back)
  _Segment3D(regionId: 'chest', a: _Vec3(0, -0.56, 0.03), b: _Vec3(0, -0.32, 0.035), rA: 0.185, rB: 0.165, zScale: 0.62),
  _Segment3D(regionId: 'back', a: _Vec3(0, -0.56, -0.035), b: _Vec3(0, -0.30, -0.04), rA: 0.182, rB: 0.160, zScale: 0.58),

  // Abdomen (Front) & Lower Back / Flank (Back)
  _Segment3D(regionId: 'abdomen', a: _Vec3(0, -0.31, 0.035), b: _Vec3(0, -0.06, 0.035), rA: 0.158, rB: 0.152, zScale: 0.60),
  _Segment3D(regionId: 'back', a: _Vec3(0, -0.30, -0.035), b: _Vec3(0, -0.06, -0.035), rA: 0.154, rB: 0.148, zScale: 0.56),

  // Pelvis & Hips / Glutes
  _Segment3D(regionId: 'hip', a: _Vec3(0, -0.05, 0.01), b: _Vec3(0, 0.09, 0.0), rA: 0.162, rB: 0.168, zScale: 0.68),
  _Segment3D(regionId: 'hip', a: _Vec3(-0.085, 0.03, -0.045), b: _Vec3(-0.085, 0.11, -0.035), rA: 0.088, rB: 0.082, zScale: 0.85),
  _Segment3D(regionId: 'hip', a: _Vec3(0.085, 0.03, -0.045), b: _Vec3(0.085, 0.11, -0.035), rA: 0.088, rB: 0.082, zScale: 0.85),

  // Shoulders & Arms (Left & Right)
  _Segment3D(regionId: 'arm', a: _Vec3(-0.20, -0.53, 0.0), b: _Vec3(-0.25, -0.45, 0.0), rA: 0.068, rB: 0.062, zScale: 0.92),
  _Segment3D(regionId: 'arm', a: _Vec3(0.20, -0.53, 0.0), b: _Vec3(0.25, -0.45, 0.0), rA: 0.068, rB: 0.062, zScale: 0.92),
  _Segment3D(regionId: 'arm', a: _Vec3(-0.25, -0.45, 0.0), b: _Vec3(-0.28, -0.24, -0.01), rA: 0.058, rB: 0.050, zScale: 0.92),
  _Segment3D(regionId: 'arm', a: _Vec3(0.25, -0.45, 0.0), b: _Vec3(0.28, -0.24, -0.01), rA: 0.058, rB: 0.050, zScale: 0.92),
  _Segment3D(regionId: 'arm', a: _Vec3(-0.28, -0.24, -0.01), b: _Vec3(-0.32, -0.02, 0.02), rA: 0.049, rB: 0.038, zScale: 0.90),
  _Segment3D(regionId: 'arm', a: _Vec3(0.28, -0.24, -0.01), b: _Vec3(0.32, -0.02, 0.02), rA: 0.049, rB: 0.038, zScale: 0.90),

  // Wrists & Hands
  _Segment3D(regionId: 'hand', a: _Vec3(-0.32, -0.02, 0.02), b: _Vec3(-0.35, 0.11, 0.03), rA: 0.036, rB: 0.044, zScale: 0.55),
  _Segment3D(regionId: 'hand', a: _Vec3(0.32, -0.02, 0.02), b: _Vec3(0.35, 0.11, 0.03), rA: 0.036, rB: 0.044, zScale: 0.55),

  // Thighs, Knees & Calves/Shins
  _Segment3D(regionId: 'leg', a: _Vec3(-0.095, 0.10, 0.0), b: _Vec3(-0.092, 0.44, 0.01), rA: 0.092, rB: 0.068, zScale: 0.94),
  _Segment3D(regionId: 'leg', a: _Vec3(0.095, 0.10, 0.0), b: _Vec3(0.092, 0.44, 0.01), rA: 0.092, rB: 0.068, zScale: 0.94),
  _Segment3D(regionId: 'leg', a: _Vec3(-0.092, 0.44, 0.01), b: _Vec3(-0.088, 0.52, 0.015), rA: 0.066, rB: 0.062, zScale: 0.94),
  _Segment3D(regionId: 'leg', a: _Vec3(0.092, 0.44, 0.01), b: _Vec3(0.088, 0.52, 0.015), rA: 0.066, rB: 0.062, zScale: 0.94),
  _Segment3D(regionId: 'leg', a: _Vec3(-0.088, 0.52, -0.005), b: _Vec3(-0.085, 0.82, -0.01), rA: 0.063, rB: 0.042, zScale: 0.94),
  _Segment3D(regionId: 'leg', a: _Vec3(0.088, 0.52, -0.005), b: _Vec3(0.085, 0.82, -0.01), rA: 0.063, rB: 0.042, zScale: 0.94),

  // Ankles & Feet
  _Segment3D(regionId: 'foot', a: _Vec3(-0.085, 0.82, -0.01), b: _Vec3(-0.092, 0.91, 0.065), rA: 0.043, rB: 0.048, zScale: 0.85),
  _Segment3D(regionId: 'foot', a: _Vec3(0.085, 0.82, -0.01), b: _Vec3(0.092, 0.91, 0.065), rA: 0.043, rB: 0.048, zScale: 0.85),
];

/// Internal 3D organs & skeletal spine rendered in 3D X-Ray mode.
const List<_Segment3D> _kXrayOrgans = [
  // Brain
  _Segment3D(regionId: 'head', a: _Vec3(0, -0.83, 0.0), b: _Vec3(0, -0.77, 0.0), rA: 0.082, rB: 0.075, kind: _SegKind.organ, organColor: Color(0xFFF48FB1)),
  // Cervical, Thoracic & Lumbar Spine
  _Segment3D(regionId: 'back', a: _Vec3(0, -0.66, -0.045), b: _Vec3(0, -0.04, -0.055), rA: 0.024, rB: 0.028, kind: _SegKind.bone, organColor: Color(0xFFE0E7FF)),
  // Lungs (Left & Right)
  _Segment3D(regionId: 'chest', a: _Vec3(-0.075, -0.50, 0.02), b: _Vec3(-0.082, -0.35, 0.02), rA: 0.062, rB: 0.070, kind: _SegKind.organ, organColor: Color(0xFF64B5F6)),
  _Segment3D(regionId: 'chest', a: _Vec3(0.075, -0.50, 0.02), b: _Vec3(0.082, -0.35, 0.02), rA: 0.062, rB: 0.070, kind: _SegKind.organ, organColor: Color(0xFF64B5F6)),
  // Heart (slightly left of sternum)
  _Segment3D(regionId: 'chest', a: _Vec3(0.032, -0.44, 0.055), b: _Vec3(0.045, -0.39, 0.062), rA: 0.044, rB: 0.038, kind: _SegKind.organ, organColor: Color(0xFFEF5350)),
  // Liver (Right Upper Quadrant — patient right is -x)
  _Segment3D(regionId: 'abdomen', a: _Vec3(-0.065, -0.29, 0.04), b: _Vec3(-0.03, -0.24, 0.04), rA: 0.062, rB: 0.046, kind: _SegKind.organ, organColor: Color(0xFFAB47BC)),
  // Stomach (Left Upper Quadrant — +x)
  _Segment3D(regionId: 'abdomen', a: _Vec3(0.055, -0.28, 0.04), b: _Vec3(0.045, -0.22, 0.04), rA: 0.048, rB: 0.042, kind: _SegKind.organ, organColor: Color(0xFFFFB74D)),
  // Kidneys (Posterior Flanks)
  _Segment3D(regionId: 'back', a: _Vec3(-0.06, -0.24, -0.03), b: _Vec3(-0.06, -0.18, -0.03), rA: 0.030, rB: 0.030, kind: _SegKind.organ, organColor: Color(0xFF26A69A)),
  _Segment3D(regionId: 'back', a: _Vec3(0.06, -0.24, -0.03), b: _Vec3(0.06, -0.18, -0.03), rA: 0.030, rB: 0.030, kind: _SegKind.organ, organColor: Color(0xFF26A69A)),
  // Digestive Tract / Lower Abdomen
  _Segment3D(regionId: 'abdomen', a: _Vec3(-0.05, -0.15, 0.038), b: _Vec3(0.05, -0.07, 0.038), rA: 0.068, rB: 0.064, kind: _SegKind.organ, organColor: Color(0xFFFF8A65)),
];

/// Maps normalized 2D `[0..1, 0..1]` body pin coordinates + `"front"`/`"back"` view
/// onto the 3D surface of our anatomical model.
_Vec3 _pinTo3D(NormPoint pin, String view, String regionId) {
  final x = (pin.x - 0.5) * 1.18;
  final y = (pin.y - 0.5) * 1.92;
  final isBack = view == 'back';
  final baseDepth = switch (regionId) {
    'head' => 0.105,
    'neck' => 0.065,
    'chest' || 'abdomen' || 'back' || 'hip' => 0.115,
    'arm' || 'hand' => 0.055,
    'leg' || 'foot' => 0.075,
    _ => 0.09,
  };
  final z = isBack ? -baseDepth : baseDepth;
  return _Vec3(x, y, z);
}

class _ProjectedHit {
  const _ProjectedHit({
    required this.regionId,
    required this.center,
    required this.path,
    required this.depth,
  });

  final String regionId;
  final Offset center;
  final Path path;
  final double depth;
}

class _ProjectedPin {
  const _ProjectedPin({
    required this.id,
    required this.label,
    required this.pos,
    required this.facing,
    required this.depth,
    required this.isSubPart,
    this.region,
    this.subPart,
  });

  final String id;
  final String label;
  final Offset pos;
  final double facing; // -1..+1 (> -0.15 means visible on front hemisphere)
  final double depth;
  final bool isSubPart;
  final BodyRegion? region;
  final BodySubPart? subPart;
}

/// Interactive 360° rotatable 3D human body stage with X-Ray organ toggle,
/// inertia spin, 3D projected hotspot pins, and direct 3D segment hit-testing.
class Body3DStage extends StatefulWidget {
  const Body3DStage({
    super.key,
    required this.kb,
    required this.lang,
    required this.selectedRegion,
    required this.xrayMode,
    required this.onSelectRegion,
    required this.onSelectSubPart,
    required this.onToggleXray,
    this.onViewChanged,
  });

  final KnowledgeBase kb;
  final AppLang lang;
  final BodyRegion? selectedRegion;
  final bool xrayMode;
  final ValueChanged<BodyRegion> onSelectRegion;
  final ValueChanged<BodySubPart> onSelectSubPart;
  final VoidCallback onToggleXray;
  final ValueChanged<BodyView>? onViewChanged;

  @override
  State<Body3DStage> createState() => Body3DStageState();
}

class Body3DStageState extends State<Body3DStage> with TickerProviderStateMixin {
  final ValueNotifier<Body3DCamera> _camera = ValueNotifier(const Body3DCamera());
  late final AnimationController _camAnim;
  late final AnimationController _inertiaAnim;
  late final AnimationController _pulseAnim;

  Body3DCamera _animStart = const Body3DCamera();
  Body3DCamera _animEnd = const Body3DCamera();
  double _baseScaleZoom = 1.0;
  Offset? _lastFocal;
  final List<_ProjectedHit> _hitCache = [];
  final List<_ProjectedPin> _pinCache = [];

  @override
  void initState() {
    super.initState();
    _camAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    )..addListener(_tickCameraTween);

    _inertiaAnim = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        final c = _camera.value;
        _setCamera(c.copyWith(yaw: _inertiaAnim.value));
      });

    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant Body3DStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRegion?.id != widget.selectedRegion?.id) {
      _focusOnRegion(widget.selectedRegion);
    }
  }

  @override
  void dispose() {
    _camAnim.dispose();
    _inertiaAnim.dispose();
    _pulseAnim.dispose();
    _camera.dispose();
    super.dispose();
  }

  void rotateToAngleDegrees(double deg) {
    _inertiaAnim.stop();
    final targetRad = deg * math.pi / 180.0;
    final cur = _camera.value;
    final shortestYaw = cur.yaw + _shortestAngleDelta(cur.yaw, targetRad);
    _animateCameraTo(cur.copyWith(yaw: shortestYaw));
  }

  static double _shortestAngleDelta(double from, double to) {
    var diff = (to - from) % (2 * math.pi);
    if (diff > math.pi) diff -= 2 * math.pi;
    if (diff < -math.pi) diff += 2 * math.pi;
    return diff;
  }

  void _setCamera(Body3DCamera next) {
    final prevView = _camera.value.dominantView;
    _camera.value = next;
    final nextView = next.dominantView;
    if (prevView != nextView) {
      widget.onViewChanged?.call(nextView);
    }
  }

  void _tickCameraTween() {
    final t = Curves.easeOutCubic.transform(_camAnim.value);
    _setCamera(
      Body3DCamera(
        yaw: _animStart.yaw + (_animEnd.yaw - _animStart.yaw) * t,
        pitch: _animStart.pitch + (_animEnd.pitch - _animStart.pitch) * t,
        zoom: _animStart.zoom + (_animEnd.zoom - _animStart.zoom) * t,
        focusY: _animStart.focusY + (_animEnd.focusY - _animStart.focusY) * t,
        focusX: _animStart.focusX + (_animEnd.focusX - _animStart.focusX) * t,
      ),
    );
  }

  void _animateCameraTo(Body3DCamera target) {
    _inertiaAnim.stop();
    _animStart = _camera.value;
    _animEnd = target;
    _camAnim.forward(from: 0);
  }

  void _focusOnRegion(BodyRegion? region) {
    final cur = _camera.value;
    if (region == null || region.isWholeBody) {
      final snapFrontOrBack = cur.dominantView == BodyView.back ? math.pi : 0.0;
      _animateCameraTo(
        Body3DCamera(
          yaw: cur.yaw + _shortestAngleDelta(cur.yaw, snapFrontOrBack),
          pitch: 0.05,
          zoom: 1.0,
          focusY: 0.0,
          focusX: 0.0,
        ),
      );
      return;
    }

    final prefersBack = !region.supportsView(BodyView.front) && region.supportsView(BodyView.back);
    final curIsBack = cur.dominantView == BodyView.back;
    double targetYaw = cur.yaw;
    if (prefersBack && !curIsBack) {
      targetYaw = cur.yaw + _shortestAngleDelta(cur.yaw, math.pi);
    } else if (!region.supportsView(BodyView.back) && curIsBack) {
      targetYaw = cur.yaw + _shortestAngleDelta(cur.yaw, 0.0);
    }

    final pin = (targetYaw.cos >= 0 ? region.frontPin : region.backPin) ?? region.zoomCenter;
    final focusY = ((pin.y - 0.5) * 1.92).clamp(-0.78, 0.78);
    final focusX = ((pin.x - 0.5) * 0.9).clamp(-0.32, 0.32);
    final zoom = region.zoomScale.clamp(1.8, 2.9);

    _animateCameraTo(
      Body3DCamera(
        yaw: targetYaw,
        pitch: 0.04,
        zoom: zoom,
        focusY: focusY,
        focusX: focusX,
      ),
    );
  }

  void _onScaleStart(ScaleStartDetails d) {
    _camAnim.stop();
    _inertiaAnim.stop();
    _baseScaleZoom = _camera.value.zoom;
    _lastFocal = d.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final prev = _lastFocal ?? d.localFocalPoint;
    final delta = d.localFocalPoint - prev;
    _lastFocal = d.localFocalPoint;

    final cur = _camera.value;
    if (d.pointerCount >= 2) {
      final nextZoom = (_baseScaleZoom * d.scale).clamp(0.9, 3.5);
      final nextFocusY = (cur.focusY - delta.dy * 0.0035 / nextZoom).clamp(-0.85, 0.85);
      _setCamera(cur.copyWith(zoom: nextZoom, focusY: nextFocusY));
    } else {
      // Smooth 360° 3D orbit drag!
      final yawStep = delta.dx * 0.0115;
      final pitchStep = (-delta.dy * 0.005).clamp(-0.2, 0.2);
      final nextPitch = (cur.pitch + pitchStep).clamp(-0.30, 0.30);
      _setCamera(cur.copyWith(yaw: cur.yaw + yawStep, pitch: nextPitch));
    }
  }

  void _onScaleEnd(ScaleEndDetails d) {
    _lastFocal = null;
    final vx = d.velocity.pixelsPerSecond.dx;
    if (vx.abs() > 140) {
      final angularVel = (vx * 0.0065).clamp(-8.0, 8.0);
      final sim = FrictionSimulation(0.14, _camera.value.yaw, angularVel);
      _inertiaAnim.animateWith(sim);
    }
  }

  void _onTapUp(TapUpDetails d) {
    final p = d.localPosition;

    // 1. Check projected 3D pins first (front-most facing pins get generous 26 px hit radius)
    _ProjectedPin? bestPin;
    var bestPinDist = 28.0 * 28.0;
    for (final pin in _pinCache) {
      if (pin.facing < -0.18) continue;
      final dx = pin.pos.dx - p.dx;
      final dy = pin.pos.dy - p.dy;
      final dist2 = dx * dx + dy * dy;
      if (dist2 < bestPinDist) {
        bestPinDist = dist2;
        bestPin = pin;
      }
    }
    if (bestPin != null) {
      HapticFeedback.selectionClick();
      if (bestPin.isSubPart && bestPin.subPart != null) {
        widget.onSelectSubPart(bestPin.subPart!);
      } else if (bestPin.region != null) {
        widget.onSelectRegion(bestPin.region!);
      }
      return;
    }

    // 2. Check 3D volumetric body mesh segments from front-most z to back!
    for (var i = _hitCache.length - 1; i >= 0; i--) {
      final hit = _hitCache[i];
      if (hit.path.contains(p)) {
        final region = widget.kb.regionById(hit.regionId);
        if (region != null) {
          HapticFeedback.selectionClick();
          widget.onSelectRegion(region);
          return;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l = KayaL10n(widget.lang);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Isolated 120 Hz RepaintBoundary for 3D volumetric canvas
        RepaintBoundary(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: _onScaleStart,
            onScaleUpdate: _onScaleUpdate,
            onScaleEnd: _onScaleEnd,
            onTapUp: _onTapUp,
            child: CustomPaint(
              painter: _Body3DPainter(
                camera: _camera,
                pulse: _pulseAnim,
                kb: widget.kb,
                lang: widget.lang,
                selectedRegion: widget.selectedRegion,
                xrayMode: widget.xrayMode,
                isDark: context.isDark,
                accent: colors.accent,
                danger: colors.danger,
                surfaceColor: colors.surface,
                textColor: colors.text,
                borderColor: colors.border,
                hitCache: _hitCache,
                pinCache: _pinCache,
              ),
            ),
          ),
        ),

        // Top-left 360° live angle compass & X-Ray switch
        Positioned(
          top: UiSpace.sm,
          left: UiSpace.sm,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<Body3DCamera>(
                valueListenable: _camera,
                builder: (context, cam, _) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(UiRadius.full),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.threed_rotation_rounded, size: 14, color: colors.accent),
                        const SizedBox(width: 5),
                        Text(
                          '3D ${cam.yawDegrees}°',
                          style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(width: 6),
              Material(
                color: widget.xrayMode ? colors.accent : colors.surface.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(UiRadius.full),
                child: InkWell(
                  borderRadius: BorderRadius.circular(UiRadius.full),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onToggleXray();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(UiRadius.full),
                      border: Border.all(
                        color: widget.xrayMode ? colors.accent : colors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.blur_on_rounded,
                          size: 14,
                          color: widget.xrayMode ? colors.onAccent : colors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l.t('X-Ray', 'एक्स-रे'),
                          style: context.text.labelSmall?.copyWith(
                            color: widget.xrayMode ? colors.onAccent : colors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Bottom 360° quick-orbit preset bar
        Positioned(
          left: UiSpace.sm,
          right: UiSpace.sm,
          bottom: UiSpace.xs,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(UiRadius.full),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _OrbitBtn(label: l.frontView, onTap: () => rotateToAngleDegrees(0)),
                  _OrbitBtn(label: l.t('Right', 'दायां'), onTap: () => rotateToAngleDegrees(90)),
                  _OrbitBtn(label: l.backView, onTap: () => rotateToAngleDegrees(180)),
                  _OrbitBtn(label: l.t('Left', 'बायां'), onTap: () => rotateToAngleDegrees(270)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

extension on double {
  double get cos => math.cos(this);
}

class _OrbitBtn extends StatelessWidget {
  const _OrbitBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(UiRadius.full),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _DrawItem {
  const _DrawItem({
    required this.depth,
    required this.seg,
    required this.pA,
    required this.pB,
    required this.radA,
    required this.radB,
    required this.normalZ,
    required this.normalX,
  });

  final double depth;
  final _Segment3D seg;
  final Offset pA;
  final Offset pB;
  final double radA;
  final double radB;
  final double normalZ;
  final double normalX;
}

class _Body3DPainter extends CustomPainter {
  _Body3DPainter({
    required this.camera,
    required this.pulse,
    required this.kb,
    required this.lang,
    required this.selectedRegion,
    required this.xrayMode,
    required this.isDark,
    required this.accent,
    required this.danger,
    required this.surfaceColor,
    required this.textColor,
    required this.borderColor,
    required this.hitCache,
    required this.pinCache,
  }) : super(repaint: Listenable.merge([camera, pulse]));

  final ValueNotifier<Body3DCamera> camera;
  final Animation<double> pulse;
  final KnowledgeBase kb;
  final AppLang lang;
  final BodyRegion? selectedRegion;
  final bool xrayMode;
  final bool isDark;
  final Color accent;
  final Color danger;
  final Color surfaceColor;
  final Color textColor;
  final Color borderColor;
  final List<_ProjectedHit> hitCache;
  final List<_ProjectedPin> pinCache;

  static const double _fov = 2.6;

  (_Vec3, Offset, double) _project(_Vec3 p, Body3DCamera cam, Size size, double baseScale) {
    final x0 = p.x - cam.focusX;
    final y0 = p.y - cam.focusY;
    final z0 = p.z;

    final cy = math.cos(cam.yaw);
    final sy = math.sin(cam.yaw);
    final x1 = x0 * cy + z0 * sy;
    final z1 = -x0 * sy + z0 * cy;

    final cp = math.cos(cam.pitch);
    final sp = math.sin(cam.pitch);
    final y2 = y0 * cp - z1 * sp;
    final z2 = y0 * sp + z1 * cp;

    final persp = _fov / (_fov - z2 * 0.65);
    final scale = baseScale * cam.zoom * persp;
    final sx = size.width * 0.5 + x1 * scale;
    final syScreen = size.height * 0.48 + y2 * scale;
    return (_Vec3(x1, y2, z2), Offset(sx, syScreen), scale);
  }

  @override
  void paint(Canvas canvas, Size size) {
    hitCache.clear();
    pinCache.clear();

    final cam = camera.value;
    final baseScale = math.min(size.width * 0.92, size.height * 0.43);

    // 1. Draw 3D ground orbit ring under feet
    _drawOrbitFloor(canvas, size, cam, baseScale);

    // 2. Project & depth-sort all 3D anatomical segments (+ internal X-Ray organs when enabled)
    final items = <_DrawItem>[];
    final cy = math.cos(cam.yaw);
    final sy = math.sin(cam.yaw);

    void collect(List<_Segment3D> list) {
      for (final seg in list) {
        final (vA, pA, sA) = _project(seg.a, cam, size, baseScale);
        final (vB, pB, sB) = _project(seg.b, cam, size, baseScale);
        final midZ = (vA.z + vB.z) * 0.5;
        // Effective apparent width blends lateral radius & zScale depth radius as body rotates
        final profileFactor = cy.abs() + sy.abs() * seg.zScale;
        final radA = seg.rA * sA * profileFactor;
        final radB = seg.rB * sB * profileFactor;
        items.add(
          _DrawItem(
            depth: midZ - (seg.kind == _SegKind.skin && xrayMode ? 0.02 : 0.0),
            seg: seg,
            pA: pA,
            pB: pB,
            radA: radA,
            radB: radB,
            normalZ: midZ,
            normalX: (vA.x + vB.x) * 0.5,
          ),
        );
      }
    }

    collect(_kBodySegments);
    if (xrayMode) {
      collect(_kXrayOrgans);
    }

    // Painter's algorithm: back-to-front by rotated Z depth
    items.sort((a, b) => a.depth.compareTo(b.depth));

    final selectedId = selectedRegion?.id;
    for (final item in items) {
      final path = _capsulePath(item.pA, item.pB, item.radA, item.radB);
      final isSelected = selectedId != null && item.seg.regionId == selectedId;

      if (item.seg.kind == _SegKind.skin) {
        final baseSkin = isSelected
            ? accent
            : (isDark ? const Color(0xFF6B8BB8) : const Color(0xFF7B9CC9));
        final light = (0.58 + item.normalZ * 1.9 - item.normalX * 0.35).clamp(0.25, 1.0);
        final litColor = Color.lerp(
          isDark ? const Color(0xFF1F2A3C) : const Color(0xFFCBD8EA),
          isSelected ? accent : (isDark ? const Color(0xFFBFD6F8) : const Color(0xFF4A78B8)),
          light,
        )!;

        final alpha = xrayMode
            ? (isSelected ? 0.34 : 0.18)
            : (selectedId == null || isSelected ? 0.94 : 0.42);

        final fillPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              litColor.withValues(alpha: alpha),
              baseSkin.withValues(alpha: alpha * 0.86),
            ],
          ).createShader(path.getBounds());

        canvas.drawPath(path, fillPaint);

        // Fresnel rim contour for crisp 3D depth separation
        final rimPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.0 : 1.0
          ..color = (isSelected ? accent : Colors.white).withValues(
            alpha: xrayMode ? 0.32 : (isDark ? 0.28 : 0.55),
          );
        canvas.drawPath(path, rimPaint);

        hitCache.add(
          _ProjectedHit(
            regionId: item.seg.regionId,
            center: Offset((item.pA.dx + item.pB.dx) * 0.5, (item.pA.dy + item.pB.dy) * 0.5),
            path: path,
            depth: item.depth,
          ),
        );
      } else {
        // 3D Internal Organ or Skeletal Spine in X-Ray mode
        final c = item.seg.organColor ?? accent;
        final organPaint = Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.25, -0.3),
            radius: 0.95,
            colors: [
              Colors.white.withValues(alpha: 0.85),
              c.withValues(alpha: 0.92),
              c.withValues(alpha: 0.65),
            ],
          ).createShader(path.getBounds());
        canvas.drawPath(path, organPaint);
      }
    }

    // 3. Project & render 3D interactive region / sub-part pins
    _paint3DPins(canvas, size, cam, baseScale);
  }

  void _drawOrbitFloor(Canvas canvas, Size size, Body3DCamera cam, double baseScale) {
    final (_, center, scale) = _project(const _Vec3(0, 0.95, 0), cam, size, baseScale);
    final rx = 0.28 * scale;
    final ry = (0.07 + cam.pitch.abs() * 0.14) * scale;
    final rect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = accent.withValues(alpha: 0.24),
    );
  }

  void _paint3DPins(Canvas canvas, Size size, Body3DCamera cam, double baseScale) {
    final pulseVal = pulse.value;
    final selected = selectedRegion;
    final cy = math.cos(cam.yaw);
    final sy = math.sin(cam.yaw);

    if (selected == null) {
      for (final r in kb.regions) {
        if (r.isWholeBody) continue;
        // Pick front or back 3D anchor depending on current 3D hemisphere, or supported side
        final useBack = (cy < 0 && r.backPin != null) || r.frontPin == null;
        final pin2d = useBack ? r.backPin : r.frontPin;
        if (pin2d == null) continue;
        final p3 = _pinTo3D(pin2d, useBack ? 'back' : 'front', r.id);
        final (rot, screenPos, _) = _project(p3, cam, size, baseScale);
        final normalZ = useBack ? -cy : cy;
        final lateralBonus = (p3.x.abs() > 0.14) ? (p3.x.sign * sy) * 0.55 : 0.0;
        final facing = (normalZ + lateralBonus).clamp(-1.0, 1.0);
        pinCache.add(
          _ProjectedPin(
            id: r.id,
            label: r.name.of(lang),
            pos: screenPos,
            facing: facing,
            depth: rot.z,
            isSubPart: false,
            region: r,
          ),
        );
      }
    } else if (!selected.isWholeBody) {
      for (final sp in selected.subParts) {
        final p3 = _pinTo3D(sp.bodyPin, sp.view, selected.id);
        final (rot, screenPos, _) = _project(p3, cam, size, baseScale);
        final isBack = sp.view == 'back';
        final normalZ = isBack ? -cy : cy;
        final lateralBonus = (p3.x.abs() > 0.05) ? (p3.x.sign * sy) * 0.5 : 0.0;
        final facing = (normalZ + lateralBonus).clamp(-1.0, 1.0);
        pinCache.add(
          _ProjectedPin(
            id: sp.id,
            label: sp.name.of(lang),
            pos: screenPos,
            facing: facing,
            depth: rot.z,
            isSubPart: true,
            region: selected,
            subPart: sp,
          ),
        );
      }
    }

    pinCache.sort((a, b) => a.depth.compareTo(b.depth));

    for (final pin in pinCache) {
      if (pin.facing < -0.25) continue;
      final vis = ((pin.facing + 0.25) / 0.65).clamp(0.25, 1.0);
      final dotColor = pin.isSubPart ? danger : accent;

      // Pulsing halo
      final haloRadius = (pin.isSubPart ? 8.0 : 7.0) + pulseVal * 9.0;
      canvas.drawCircle(
        pin.pos,
        haloRadius,
        Paint()..color = dotColor.withValues(alpha: (1.0 - pulseVal) * 0.38 * vis),
      );

      // Core 3D pin sphere
      canvas.drawCircle(
        pin.pos,
        pin.isSubPart ? 6.5 : 6.0,
        Paint()..color = dotColor.withValues(alpha: vis),
      );
      canvas.drawCircle(
        pin.pos,
        pin.isSubPart ? 6.5 : 6.0,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = Colors.white.withValues(alpha: vis),
      );

      // Crisp floating label pill on zoomed sub-parts (or front-most pins)
      if (pin.isSubPart && vis > 0.45) {
        final tp = TextPainter(
          text: TextSpan(
            text: pin.label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: vis),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 132);

        final placeLeft = pin.pos.dx > size.width * 0.54;
        final pillW = tp.width + 12;
        final pillH = tp.height + 6;
        final pillLeft = placeLeft ? pin.pos.dx - pillW - 10 : pin.pos.dx + 10;
        final pillTop = pin.pos.dy - pillH * 0.5;
        final rrect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            pillLeft.clamp(4.0, math.max(4.0, size.width - pillW - 4)),
            pillTop.clamp(4.0, math.max(4.0, size.height - pillH - 36)),
            pillW,
            pillH,
          ),
          const Radius.circular(999),
        );
        canvas.drawRRect(
          rrect,
          Paint()..color = const Color(0xE018202C).withValues(alpha: 0.88 * vis),
        );
        tp.paint(canvas, Offset(rrect.left + 6, rrect.top + 3));
      }
    }
  }

  static Path _capsulePath(Offset a, Offset b, double rA, double rB) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1.0) {
      return Path()..addOval(Rect.fromCircle(center: a, radius: math.max(rA, rB)));
    }
    final angle = math.atan2(dy, dx);
    final perp = angle + math.pi / 2;
    final c = math.cos(perp);
    final s = math.sin(perp);

    final a1 = Offset(a.dx + rA * c, a.dy + rA * s);
    final b1 = Offset(b.dx + rB * c, b.dy + rB * s);
    final p = Path()
      ..moveTo(a1.dx, a1.dy)
      ..lineTo(b1.dx, b1.dy)
      ..arcTo(Rect.fromCircle(center: b, radius: rB), perp, -math.pi, false)
      ..arcTo(Rect.fromCircle(center: a, radius: rA), perp - math.pi, -math.pi, false)
      ..close();
    return p;
  }

  @override
  bool shouldRepaint(covariant _Body3DPainter old) =>
      old.selectedRegion?.id != selectedRegion?.id ||
      old.xrayMode != xrayMode ||
      old.lang != lang ||
      old.isDark != isDark;
}
