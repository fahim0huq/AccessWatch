// Routes and services. With the areas, these are the layers people tap.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../data/models/route_line.dart';
import '../../data/models/service_point.dart';
import '../../l10n/app_localizations.dart';
import '../../state/map_state.dart';
import '../../state/providers.dart';
import '../../state/route_view.dart';
import '../../theme/app_theme.dart';
import '../../utils/labels.dart';

export 'area_layers.dart';
export 'my_location_layer.dart';

/// Smallest tap area for anything on the map (Material and Android guidance).
const minTapTarget = 48.0;

/// Service names appear from this zoom; below it they would pile on top of each other.
const serviceLabelMinZoom = 15.0;

IconData serviceIcon(ServiceType type) => switch (type) {
  ServiceType.clinic => Icons.local_hospital_rounded,
  ServiceType.market => Icons.storefront_rounded,
  ServiceType.shelter => Icons.night_shelter_rounded,
  ServiceType.aidDepot => Icons.warehouse_rounded,
};

/// Safest is solid violet, shortest dashed brown, both with a white edge. Dashed goes on top so both show
/// where the two routes are the same. With a pocket selected, only its routes show.
class RoutesLayer extends ConsumerStatefulWidget {
  final ValueChanged<List<RouteLine>> onTap;

  const RoutesLayer({super.key, required this.onTap});

  @override
  ConsumerState<RoutesLayer> createState() => _RoutesLayerState();
}

class _RoutesLayerState extends ConsumerState<RoutesLayer> {
  final LayerHitNotifier<RouteLine> _hit = ValueNotifier(null);

  @override
  void dispose() {
    _hit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opacity = ref.watch(mapOpacityProvider)[MapLayer.routes]!;
    final selected = ref.watch(selectedPocketIdProvider);
    final only = ref.watch(selectedRouteProvider);
    final highlight = ref.watch(highlightedRouteProvider);
    // One chosen route alone; else one area's routes; else all of them.
    final routes = only != null
        ? [only]
        : ref.watch(loadedBundleProvider).routes.where((r) => selected == null || r.pocketId == selected).toList();
    Polyline<RouteLine> line(RouteLine route, {bool emphasis = false}) {
      final safest = route.routeType == RouteType.safest;
      return Polyline<RouteLine>(
        points: route.points,
        hitValue: route,
        strokeWidth: (safest ? 5 : 2.5) + (emphasis ? 4 : 0),
        color: (safest ? AppColors.safestRoute : AppColors.shortestRoute).withValues(alpha: opacity),
        borderStrokeWidth: safest || emphasis ? 2 : 0,
        borderColor: emphasis ? AppColors.ink : AppColors.surface,
        pattern: safest ? const StrokePattern.solid() : StrokePattern.dashed(segments: const [9, 6]),
      );
    }

    return GestureDetector(
      excludeFromSemantics: true,
      onTap: () {
        final hits = _hit.value?.hitValues;
        // Copied: the map library reuses this list for its next hit test.
        if (hits != null && hits.isNotEmpty) widget.onTap(List.of(hits));
      },
      child: PolylineLayer<RouteLine>(
        hitNotifier: _hit,
        polylines: [
          for (final type in const [RouteType.safest, RouteType.shortest])
            for (final route in routes.where((r) => r.routeType == type && !sameRoute(r, highlight))) line(route),
          // The highlighted one on top, wider, with an outline.
          for (final route in routes.where((r) => sameRoute(r, highlight))) line(route, emphasis: true),
        ],
      ),
    );
  }
}

class ServicesLayer extends ConsumerWidget {
  final ValueChanged<ServicePoint> onTap;

  /// Which kinds of place to show.
  final Set<ServiceType> types;

  const ServicesLayer({super.key, required this.onTap, required this.types});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final labelled = MapCamera.of(context).zoom >= serviceLabelMinZoom;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return MarkerLayer(
      markers: [
        for (final service in ref.watch(loadedBundleProvider).services)
          if (types.contains(service.type))
            Marker(
              point: service.point,
              width: labelled ? 120 * scale : minTapTarget,
              height: labelled ? minTapTarget + 26 * scale : minTapTarget,
              // The icon sits on the point, with its name below it.
              alignment: labelled ? const Alignment(0, 0.2) : Alignment.center,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(service),
                child: Semantics(
                  button: true,
                  label: '${l.serviceType(service.type)}: ${l.serviceName(service)}',
                  excludeSemantics: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ServiceIcon(service: service),
                      if (labelled)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.surface.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              l.serviceName(service),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.ink, fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _ServiceIcon extends StatelessWidget {
  final ServicePoint service;

  const _ServiceIcon({required this.service});

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    decoration: BoxDecoration(
      color: AppColors.brand,
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.surface, width: 1.5),
    ),
    child: Icon(serviceIcon(service.type), size: 16, color: AppColors.surface),
  );
}
