// The cut-off areas on the map and their numbered pins.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../data/models/pocket.dart';
import '../../l10n/app_localizations.dart';
import '../../state/map_state.dart';
import '../../state/mission_state.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import '../../utils/labels.dart';
import '../ui/mode_look.dart';
import 'feature_layers.dart' show minTapTarget;
import 'flood_layers.dart' show mapPolygon;

class PocketAreasLayer extends ConsumerStatefulWidget {
  final ValueChanged<Pocket> onTap;

  const PocketAreasLayer({super.key, required this.onTap});

  @override
  ConsumerState<PocketAreasLayer> createState() => _PocketAreasLayerState();
}

class _PocketAreasLayerState extends ConsumerState<PocketAreasLayer> {
  final LayerHitNotifier<Pocket> _hit = ValueNotifier(null);

  @override
  void dispose() {
    _hit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opacity = ref.watch(mapOpacityProvider)[MapLayer.pockets]!;
    final selected = ref.watch(selectedPocketIdProvider);
    final pockets = ref.watch(loadedBundleProvider).pockets;
    // With one area chosen, the others step back.
    bool faded(Pocket p) => selected != null && p.id != selected;
    return GestureDetector(
      excludeFromSemantics: true,
      onTap: () {
        final hits = _hit.value?.hitValues;
        if (hits != null && hits.isNotEmpty) widget.onTap(hits.first);
      },
      child: PolygonLayer<Pocket>(
        hitNotifier: _hit,
        polygons: [
          for (final pocket in pockets)
            for (final polygon in pocket.polygons) ...[
              // A white edge under the coloured one, so it reads on water and on land.
              if (!faded(pocket)) mapPolygon<Pocket>(polygon, Colors.transparent, border: AppColors.surface, width: 5),
              mapPolygon<Pocket>(
                polygon,
                modeMapColor(pocket.accessMode).withValues(alpha: faded(pocket) ? opacity / 2 : opacity),
                border: modeMapColor(pocket.accessMode).withValues(alpha: faded(pocket) ? 0.4 : 1),
                width: pocket.id == selected ? 3 : 2,
                hit: pocket,
              ),
            ],
        ],
      ),
    );
  }
}

/// Area pins: the mode icon and the area's place in Who needs help. The words are
/// in the screen-reader label; the icon and the colour say boat or truck.
/// Pills that would cover a higher-ranked one wait until the map is zoomed in.
class PocketLabelsLayer extends ConsumerWidget {
  final ValueChanged<Pocket> onTap;

  const PocketLabelsLayer({super.key, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final camera = MapCamera.of(context);
    final selected = ref.watch(selectedPocketIdProvider);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final rankOf = {for (final r in ref.watch(rankedMissionsProvider)) r.mission.pocketId: r};
    final width = 64.0 * scale, height = (minTapTarget * scale).clamp(minTapTarget, 80.0);
    final ordered = [...ref.watch(loadedBundleProvider).pockets]
      ..sort(
        (a, b) => (a.id == selected ? -1 : rankOf[a.id]!.rank).compareTo(b.id == selected ? -1 : rankOf[b.id]!.rank),
      );

    final placed = <Rect>[];
    final markers = <Marker>[];
    for (final pocket in ordered) {
      // The pin's tip is on the point, so its box is above it.
      final at = camera.latLngToScreenOffset(pocket.point);
      final box = Rect.fromLTWH(at.dx - width / 2, at.dy - height, width, height);
      if (placed.any(box.overlaps)) continue;
      placed.add(box);
      final ranked = rankOf[pocket.id]!;
      final isSelected = pocket.id == selected;
      markers.add(
        Marker(
          key: ValueKey('area-pill-${pocket.id}'),
          point: pocket.point,
          width: width,
          height: height,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(pocket),
            child: Semantics(
              button: true,
              label: l.areaMarkerLabel(
                '${ranked.rank}',
                l.areaName(ranked, rankOf.values.toList()),
                modeWords(l, pocket.accessMode),
              ),
              excludeSemantics: true,
              child: _AreaPin(rank: ranked.rank, mode: pocket.accessMode, selected: isSelected),
            ),
          ),
        ),
      );
    }
    return MarkerLayer(markers: markers);
  }
}

/// A labelled map pin: white on the solid mode colour, its tip on the place.
class _AreaPin extends StatelessWidget {
  final int rank;
  final AccessMode mode;
  final bool selected;

  const _AreaPin({required this.rank, required this.mode, required this.selected});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      Flexible(
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 4, 11, 4),
          decoration: BoxDecoration(
            color: modeMapColor(mode),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? AppColors.ink : AppColors.surface, width: 2.5),
            boxShadow: AppShadows.map,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(modeIcon(mode), size: 17, color: AppColors.surface),
              Text(
                '$rank',
                style: const TextStyle(
                  color: AppColors.surface,
                  fontSize: 15,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
      CustomPaint(size: const Size(14, 8), painter: _TipPainter(modeMapColor(mode))),
    ],
  );
}

class _TipPainter extends CustomPainter {
  final Color color;

  const _TipPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_TipPainter old) => old.color != color;
}
