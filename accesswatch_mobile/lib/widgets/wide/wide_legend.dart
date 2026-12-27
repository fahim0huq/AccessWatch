// The legend on the wide map: only what the map is drawing now.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../l10n/app_localizations.dart';
import '../../state/map_state.dart';
import '../../state/providers.dart';
import '../../state/route_view.dart';
import '../../theme/app_theme.dart';
import '../../utils/labels.dart';
import '../map/map_legend.dart' show CompareLegend, LegendRow, legendLine, legendSwatch;
import '../mission_card_sections.dart' show depthColor;
import '../ui/mode_look.dart';

class WideLegend extends ConsumerWidget {
  const WideLegend({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(mapLayersProvider);
    if (on.contains(MapLayer.compare)) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 360, maxHeight: MediaQuery.sizeOf(context).height * 0.5),
        child: const SingleChildScrollView(child: CompareLegend()),
      );
    }
    final l = AppLocalizations.of(context)!;
    final fmt = Fmt.of(context);
    final bundle = ref.watch(loadedBundleProvider);
    final one = ref.watch(selectedRouteProvider);
    final routes = on.contains(MapLayer.routes);
    final modes = {for (final p in bundle.pockets) p.accessMode};
    final rows = [
      if (on.contains(MapLayer.flood)) LegendRow(legendSwatch(mapFloodColor), l.layerFlood),
      if (on.contains(MapLayer.depthZones) || on.contains(MapLayer.floodedRoads))
        for (final d in const [DepthClass.shallow, DepthClass.medium, DepthClass.deep])
          LegendRow(
            legendSwatch(depthColor(d)),
            '${l.depthClass(d)} ${l.depthRange(d, bundle.manifest.depthClasses, fmt)}',
          ),
      if (on.contains(MapLayer.pockets))
        for (final mode in AccessMode.values)
          if (modes.contains(mode)) LegendRow(legendSwatch(modeMapColor(mode)), modeWords(l, mode)),
      if (routes || one?.routeType == RouteType.safest) LegendRow(legendLine(AppColors.safestRoute), l.legendSafest),
      if ((routes && one == null) || one?.routeType == RouteType.shortest)
        LegendRow(legendLine(AppColors.shortestRoute, dashed: true), l.legendShortest),
      LegendRow(legendLine(AppColors.inkSecondary, dashed: true), l.legendRadarArea),
    ];
    return Container(
      key: const ValueKey('wide-legend'),
      width: 260,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.map,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }
}
