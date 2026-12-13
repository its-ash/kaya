import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:theme/theme.dart';

import '../engine/models.dart';
import '../engine/triage_session.dart';
import '../l10n/kaya_l10n.dart';
import '../widgets/kaya_helpers.dart';
import '../widgets/symptom_option_card.dart';
import 'result_screen.dart';

class TriageFlowScreen extends StatefulWidget {
  const TriageFlowScreen({
    super.key,
    required this.services,
    required this.region,
    required this.subPart,
  });

  final KayaServices services;
  final BodyRegion region;
  final BodySubPart subPart;

  @override
  State<TriageFlowScreen> createState() => _TriageFlowScreenState();
}

class _TriageFlowScreenState extends State<TriageFlowScreen> {
  late final TriageSession _session;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _session = TriageSession(
      kb: widget.services.kb,
      region: widget.region,
      subPart: widget.subPart,
    )..addListener(_onSessionUpdate);
  }

  @override
  void dispose() {
    _session
      ..removeListener(_onSessionUpdate)
      ..dispose();
    super.dispose();
  }

  void _onSessionUpdate() {
    if (!mounted) return;
    if (_session.stage == TriageStage.completed &&
        _session.result != null &&
        !_navigated) {
      _navigated = true;
      final res = _session.result!;
      widget.services.history.addResult(res);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            services: widget.services,
            result: res,
          ),
        ),
      );
      return;
    }
    setState(() {});
  }

  void _handleBack() {
    if (_session.goBack()) {
      HapticFeedback.lightImpact();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.services.locale.lang;
    final l = KayaL10n(lang);
    final colors = context.colors;
    final node = _session.currentNode;
    final isContext = _session.stage == TriageStage.contextRefine;

    return PopScope(
      canPop: !_session.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _session.canGoBack) {
          _session.goBack();
        }
      },
      child: UiScaffold(
        appBar: UiAppBar(
          title: widget.subPart.name.of(lang),
          subtitle: widget.region.name.of(lang),
          onBack: _handleBack,
          actions: [
            UiChip(
              lang.toggled.shortLabel,
              variant: UiChipVariant.soft,
              size: UiSize.sm,
              onTap: () => widget.services.locale.toggle(),
            ),
            const SizedBox(width: UiSpace.sm),
          ],
        ),
        scrollable: true,
        maxWidth: 720,
        bottomBar: isContext
            ? UiBottomBar(
                child: UiButton(
                  l.seeResultCta,
                  icon: Icons.fact_check_rounded,
                  size: UiSize.lg,
                  expand: true,
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    _session.completeWithContext();
                  },
                ),
              )
            : null,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Compact anatomy header + progress bar
            UiSurface(
              padding: const EdgeInsets.all(UiSpace.md),
              border: true,
              child: Row(
                children: [
                  AnatomyVisualFrame(
                    assetPath: widget.region.image,
                    size: 56,
                    radius: UiRadius.md,
                    padding: 2,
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
                                l.stepLabel(
                                  _session.currentStepNumber,
                                  _session.estimatedTotalSteps,
                                ),
                                style: context.text.labelMedium?.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                            if (node?.isRedFlagCheck == true)
                              UiStatusPill(
                                l.safetyCheckBadge,
                                status: UiStatus.danger,
                                icon: Icons.health_and_safety_rounded,
                                size: UiSize.sm,
                              ),
                          ],
                        ),
                        const SizedBox(height: UiSpace.sm),
                        UiProgressBar(
                          _session.progress,
                          status: node?.isRedFlagCheck == true
                              ? UiStatus.danger
                              : UiStatus.accent,
                          height: 6,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: UiSpace.lg),

            // Animated Question or Context Refine body
            AnimatedSwitcher(
              duration: context.motion(UiMotion.normal),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.04, 0),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: isContext
                  ? _ContextStepBody(
                      key: const ValueKey('context_step'),
                      session: _session,
                      l10n: l,
                    )
                  : node != null
                      ? _QuestionStepBody(
                          key: ValueKey(node.id),
                          node: node,
                          lang: lang,
                          onChoose: (opt) {
                            HapticFeedback.selectionClick();
                            _session.selectOption(opt);
                          },
                        )
                      : const SizedBox.shrink(),
            ),

            // Answered path summary chips
            if (_session.history.isNotEmpty) ...[
              const SizedBox(height: UiSpace.xl),
              Row(
                children: [
                  UiButton(
                    l.backStep,
                    icon: Icons.arrow_back_rounded,
                    variant: UiButtonVariant.outline,
                    size: UiSize.sm,
                    onPressed: _handleBack,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuestionStepBody extends StatelessWidget {
  const _QuestionStepBody({
    super.key,
    required this.node,
    required this.lang,
    required this.onChoose,
  });

  final TreeNode node;
  final AppLang lang;
  final ValueChanged<TreeOption> onChoose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          node.question.of(lang),
          style: context.text.headlineSmall,
        ),
        if (node.subtitle != null) ...[
          const SizedBox(height: UiSpace.xs),
          Text(
            node.subtitle!.of(lang),
            style: context.text.bodyMedium?.copyWith(color: colors.textMuted),
          ),
        ],
        const SizedBox(height: UiSpace.lg),
        for (var i = 0; i < node.options.length; i++) ...[
          SymptomOptionCard(
            option: node.options[i],
            lang: lang,
            onTap: () => onChoose(node.options[i]),
          ),
          if (i < node.options.length - 1) const SizedBox(height: UiSpace.md),
        ],
      ],
    );
  }
}

class _ContextStepBody extends StatelessWidget {
  const _ContextStepBody({
    super.key,
    required this.session,
    required this.l10n,
  });

  final TriageSession session;
  final KayaL10n l10n;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.contextTitle, style: context.text.headlineSmall),
        const SizedBox(height: UiSpace.xs),
        Text(
          l10n.contextSubtitle,
          style: context.text.bodyMedium?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: UiSpace.xl),

        Text(l10n.intensityLabel, style: context.text.titleSmall),
        const SizedBox(height: UiSpace.sm),
        UiChoiceCards<PainIntensity>(
          options: [
            UiChoice(
              PainIntensity.mild,
              l10n.mild,
              description: l10n.mildHint,
              icon: Icons.sentiment_satisfied_rounded,
            ),
            UiChoice(
              PainIntensity.moderate,
              l10n.moderate,
              description: l10n.moderateHint,
              icon: Icons.sentiment_neutral_rounded,
            ),
            UiChoice(
              PainIntensity.severe,
              l10n.severe,
              description: l10n.severeHint,
              icon: Icons.sentiment_very_dissatisfied_rounded,
            ),
          ],
          value: session.intensity,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            session.setIntensity(v);
          },
        ),
        const SizedBox(height: UiSpace.xl),

        Text(l10n.durationLabel, style: context.text.titleSmall),
        const SizedBox(height: UiSpace.sm),
        UiChoiceChips<SymptomDuration>(
          options: [
            UiChoice(SymptomDuration.hours, l10n.durHours),
            UiChoice(SymptomDuration.fewDays, l10n.durFewDays),
            UiChoice(SymptomDuration.oneToTwoWeeks, l10n.durWeeks),
            UiChoice(SymptomDuration.overTwoWeeks, l10n.durChronic),
          ],
          value: session.duration,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            session.setDuration(v);
          },
        ),
      ],
    );
  }
}
