// Every layer the Map can draw, in drawing order, from the saved layer choice.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../data/bundle_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../state/connectivity.dart';
import '../../state/location.dart';
import '../../state/map_state.dart';
import '../../state/providers.dart';
import '../../state/route_view.dart';
import 'area_select.dart';
import 'care_route_layer.dart';
import 'feature_layers.dart';
import 'flood_layers.dart';
import 'layers_sheet.dart';
import 'map_chrome.dart';
import 'map_sheets.dart';
import 'radar_area_layer.dart';
import 'route_start_layer.dart';
import '../wide/wide.dart';

/// A calmer base map: softer colours and contrast, so the flood and the areas stand out.
/// Roads, water and place names keep their usual colours.
const calmBaseMap = ColorFilter.matrix(<double>[
  0.618, 0.308, 0.031, 0, 10, //
  0.092, 0.834, 0.031, 0, 10, //
  0.092, 0.308, 0.557, 0, 10, //
  0, 0, 0, 1, 0,
]);

List<Widget> mapLayerList(
  BuildContext context,
  WidgetRef ref, {
  required Widget tiles,
  required ValueChanged<String> onPocket,
}) {
  final l = AppLocalizations.of(context)!;
  final bundle = ref.watch(loadedBundleProvider);
  final me = ref.watch(locationControllerProvider);
  final layers = ref.watch(mapLayersProvider);
  final compare = layers.contains(MapLayer.compare);
  final b = bundle.manifest.bounds;
  // An area chosen from Who needs help shows its own routes even with the routes layer off.
  // On a wide screen the area's page chooses its route, and the Routes chip can switch it off.
  final chosenRoute = ref.watch(selectedRouteProvider);
  final showRoutes =
      layers.contains(MapLayer.routes) ||
      (ref.watch(selectedPocketIdProvider) != null && !isWide(context)) ||
      chosenRoute != null;
  return [
    if (ref.watch(showBaseTilesProvider) && ref.watch(onlineProvider).valueOrNull != false)
      ColorFiltered(colorFilter: calmBaseMap, child: tiles),
    const RadarAreaLayer(),
    if (compare)
      OverlayImageLayer(
        overlayImages: [
          OverlayImage(
            bounds: LatLngBounds(LatLng(b.south, b.west), LatLng(b.north, b.east)),
            imageProvider: const AssetImage(BundleRepository.compareImageAsset),
            opacity: ref.watch(mapOpacityProvider)[MapLayer.compare]!,
            filterQuality: FilterQuality.none,
          ),
        ],
      )
    else ...[
      if (layers.contains(MapLayer.depthZones)) const DepthZonesLayer(),
      if (layers.contains(MapLayer.flood)) const FloodLayer(),
      if (layers.contains(MapLayer.floodBaseline)) const BaselineFloodLayer(),
      if (layers.contains(MapLayer.floodEms)) const EmsFloodLayer(),
    ],
    if (layers.contains(MapLayer.allRoads)) const AllRoadsLayer(),
    if (layers.contains(MapLayer.floodedRoads)) const FloodedRoadsLayer(),
    if (layers.contains(MapLayer.pockets)) PocketAreasLayer(onTap: (p) => onPocket(p.id)),
    if (showRoutes)
      RoutesLayer(
        onTap: (hits) {
          ref.read(highlightedRouteProvider.notifier).state = hits.first;
          showRoutesSheet(context, hits);
        },
      ),
    if (layers.contains(MapLayer.pockets)) PocketLabelsLayer(onTap: (p) => onPocket(p.id)),
    if (placeLayers.keys.any(layers.contains))
      ServicesLayer(
        types: {
          for (final e in placeLayers.entries)
            if (layers.contains(e.key)) e.value,
        },
        onTap: (s) => showServiceSheet(context, ref, s),
      ),
    if (chosenRoute != null && !layers.contains(MapLayer.depot)) const RouteStartLayer(),
    const CareRouteLayer(),
    if (me.position != null)
      MyLocationLayer(position: me.position!, isTest: me.isStandIn, label: me.isSample ? l.sampleNotice : null),
    // On a phone the scale bar is a full-screen tool.
    if (isWide(context))
      const Scalebar(alignment: Alignment.bottomLeft, padding: EdgeInsets.fromLTRB(16, 0, 0, 6))
    else if (ref.watch(mapFullScreenProvider))
      const Scalebar(alignment: Alignment.bottomLeft, padding: EdgeInsets.fromLTRB(12, 0, 0, 8)),
    const SelectionBoxLayer(),
    const OsmAttribution(),
  ];
}
