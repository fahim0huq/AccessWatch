// The side panel's first page: every area, most urgent first, beside the map.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/mission_ranking.dart';
import '../../l10n/app_localizations.dart';
import '../../router.dart';
import '../../screens/help_first_screen.dart' show showGroupAlertChooser;
import '../../state/mission_state.dart';
import '../../state/providers.dart';
import '../../state/tour_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/area_groups.dart';
import '../../utils/labels.dart';
import '../ui/kit.dart';
import '../ui/look.dart';
import '../ui/mode_look.dart';

class WideAreaList extends ConsumerStatefulWidget {
  /// True for the one the tour points at (the list has two routes).
  final bool tourTarget;

  const WideAreaList({super.key, this.tourTarget = false});

  @override
  ConsumerState<WideAreaList> createState() => _WideAreaListState();
}

class _WideAreaListState extends ConsumerState<WideAreaList> {
  AreaGroup _filter = AreaGroup.all;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final fmt = Fmt.of(context);
    final text = Theme.of(context).textTheme;
    final bundle = ref.watch(loadedBundleProvider);
    final ranked = ref.watch(rankedMissionsProvider);
    final stats = bundle.manifest.stats;
    final places = {for (final m in bundle.missions) m.nearestPlace}.toList()..sort();
    final date = fmt.date(bundle.manifest.dates.nisarAfter);
    final shown = _filter.of(ranked);

    Widget pill(AreaGroup group, String Function(String) label, {IconData? icon}) {
      final count = group.of(ranked).length;
      return FilterPill(
        label: label(fmt.count(count)),
        icon: icon,
        selected: _filter == group,
        onTap: () => setState(() => _filter = group),
      );
    }

    bool has(AreaGroup group) => group.of(ranked).isNotEmpty;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                Padding(
                  key: widget.tourTarget ? TourTargets.summaryCard : null,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(header: true, child: Text(l.mapAreasCutOff(stats.pockets), style: text.headlineSmall)),
                      const SizedBox(height: 4),
                      Text(
                        l.mapPeopleNear(fmt.count(roundForDisplay(stats.populationEstimate)), l.placeList(places)),
                        style: text.bodyLarge!.copyWith(color: AppColors.inkSecondary),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          pill(AreaGroup.all, l.filterAllCount),
                          if (has(AreaGroup.boat))
                            pill(AreaGroup.boat, l.filterBoatCount, icon: Icons.directions_boat_rounded),
                          if (has(AreaGroup.vehicle))
                            pill(AreaGroup.vehicle, l.filterVehicleShort, icon: Icons.local_shipping_rounded),
                          if (has(AreaGroup.foot))
                            pill(AreaGroup.foot, l.filterFootCount, icon: Icons.directions_walk_rounded),
                        ],
                      ),
                      if (!ref.watch(priorityWeightsProvider).isPublished) ...[
                        const SizedBox(height: 12),
                        StatusChip(icon: Icons.tune_rounded, label: l.customWeightsNote, tone: Tone.notice),
                      ],
                    ],
                  ),
                ),
                const Divider(),
                if (shown.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(l.noAreasForFilter)),
                for (final r in shown) _AreaRow(ranked: r, all: ranked),
              ],
            ),
          ),
          WidePanelFooter(
            button: BigButton(
              key: widget.tourTarget ? TourTargets.helpTab : null,
              icon: Icons.campaign_rounded,
              label: l.shareGroupButton,
              onPressed: () => showGroupAlertChooser(context, ref),
            ),
            note: bundle.manifest.qualityFlags.isNotEmpty ? l.mapPreliminary(date) : l.mapSnapshot(date),
            onNote: () => context.go(AppRoutes.about),
          ),
        ],
      ),
    );
  }
}

class _AreaRow extends StatelessWidget {
  final RankedMission ranked;
  final List<RankedMission> all;

  const _AreaRow({required this.ranked, required this.all});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final m = ranked.mission;
    final name = l.areaName(ranked, all);
    final people = l.populationEstimate(Fmt.of(context).count(m.population));
    return Semantics(
      button: true,
      label: l.areaCardLabel('${ranked.rank}', name, people, modeWords(l, m.accessMode)),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('area-row-${m.pocketId}'),
        onTap: () => context.go(AppRoutes.area(m.pocketId)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.surfaceMuted)),
          ),
          child: Row(
            children: [
              SolidRank(rank: ranked.rank, mode: m.accessMode),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: text.titleSmall),
                    Text(people, style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: ModeChip(mode: m.accessMode),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The action and the small data note, always in view under the panel.
class WidePanelFooter extends StatelessWidget {
  final Widget button;
  final String? note;
  final VoidCallback? onNote;

  const WidePanelFooter({super.key, required this.button, this.note, this.onNote});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(20, 14, 20, note == null ? 14 : 4),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        button,
        if (note != null)
          InkWell(
            onTap: onNote,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.tap),
              child: Row(
                spacing: 8,
                children: [
                  const Icon(Icons.info_rounded, size: 18, color: AppColors.boat),
                  Expanded(child: Text(note!, style: Theme.of(context).textTheme.bodySmall)),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
