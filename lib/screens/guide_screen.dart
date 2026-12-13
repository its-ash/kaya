import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../engine/models.dart';
import '../l10n/kaya_l10n.dart';
import '../widgets/kaya_helpers.dart';
import 'condition_detail_screen.dart';
import 'triage_flow_screen.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key, required this.services});

  final KayaServices services;

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String? _selectedRegionId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.services.locale.lang;
    final l = KayaL10n(lang);
    final kb = widget.services.kb;
    final hit = kb.search(_query);

    final filteredConditions = _selectedRegionId == null
        ? hit.conditions
        : hit.conditions
            .where((c) => c.regionId == _selectedRegionId)
            .toList(growable: false);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            UiSpace.page,
            UiSpace.md,
            UiSpace.page,
            UiSpace.sm,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UiSearchField(
                  controller: _searchCtrl,
                  hint: l.searchBodyHint,
                  onChanged: (v) => setState(() => _query = v),
                  onClear: () => setState(() => _query = ''),
                ),
                const SizedBox(height: UiSpace.sm),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      UiChip(
                        l.guideAll,
                        selected: _selectedRegionId == null,
                        onTap: () => setState(() => _selectedRegionId = null),
                      ),
                      const SizedBox(width: UiSpace.xs),
                      for (final r in kb.regions) ...[
                        UiChip(
                          r.name.of(lang),
                          selected: _selectedRegionId == r.id,
                          onTap: () => setState(() => _selectedRegionId = r.id),
                        ),
                        const SizedBox(width: UiSpace.xs),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Matching body sub-parts when actively searching
        if (_query.trim().isNotEmpty && hit.subParts.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: UiSpace.page,
              vertical: UiSpace.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: UiSection(
                title: l.regionsHeading,
                child: UiListGroup(
                  children: [
                    for (final sp in hit.subParts)
                      UiListTile(
                        sp.name.of(lang),
                        subtitle: sp.hint.of(lang),
                        leading: AnatomyVisualFrame(
                          assetPath: sp.symptomImage,
                          size: 40,
                          radius: UiRadius.sm,
                          padding: 2,
                          transparentAsset: true,
                        ),
                        chevron: true,
                        onTap: () {
                          final region = kb.regionById(sp.regionId);
                          if (region == null) return;
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TriageFlowScreen(
                                services: widget.services,
                                region: region,
                                subPart: sp,
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),

        if (filteredConditions.isEmpty &&
            (_query.trim().isEmpty || hit.subParts.isEmpty))
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(UiSpace.xl),
                child: UiEmptyState(
                  title: l.noMatchesTitle,
                  message: l.noMatchesBody,
                  icon: Icons.search_off_rounded,
                ),
              ),
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              UiSpace.page,
              UiSpace.sm,
              UiSpace.page,
              UiSpace.xs,
            ),
            sliver: SliverToBoxAdapter(
              child: UiSectionHeader(
                '${l.conditionsHeading} (${filteredConditions.length})',
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              UiSpace.page,
              0,
              UiSpace.page,
              UiSpace.xxl,
            ),
            sliver: UiSliverListGroup(
              itemCount: filteredConditions.length,
              itemBuilder: (context, i) {
                final c = filteredConditions[i];
                final isEmergency = c.urgency == UrgencyLevel.emergency;
                return UiListTile(
                  c.name.of(lang),
                  subtitle: c.specialist.of(lang),
                  leading: AnatomyVisualFrame(
                    assetPath: c.image,
                    size: 42,
                    radius: UiRadius.sm,
                    padding: 2,
                    transparentAsset: isEmergency,
                    tintStatus: isEmergency ? UiStatus.danger : null,
                  ),
                  trailing: UrgencyBadge(
                    urgency: c.urgency,
                    l10n: l,
                    size: UiSize.sm,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ConditionDetailScreen(
                        services: widget.services,
                        condition: c,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
