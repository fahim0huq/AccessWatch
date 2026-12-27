// Where the radar map ends: a dashed frame, with everything outside it paler.
// Without it the flood seems to stop at a straight line.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../state/providers.dart';
import '../../theme/app_theme.dart';

/// Far enough around the area to fill the view at the lowest zoom.
const _marginDegrees = 12.0;

class RadarAreaLayer extends ConsumerWidget {
  const RadarAreaLayer({super.key});

  static List<LatLng> _ring(double west, double south, double east, double north) => [
    LatLng(north, west),
    LatLng(north, east),
    LatLng(south, east),
    LatLng(south, west),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(loadedBundleProvider).manifest.bounds;
    final area = _ring(b.west, b.south, b.east, b.north);
    return Stack(
      children: [
        PolygonLayer(
          polygons: [
            Polygon(
              points: _ring(
                b.west - _marginDegrees,
                b.south - _marginDegrees,
                b.east + _marginDegrees,
                b.north + _marginDegrees,
              ),
              holePointsList: [area],
              color: AppColors.mapOutside,
            ),
          ],
        ),
        PolylineLayer(
          polylines: [
            Polyline(
              points: [...area, area.first],
              strokeWidth: 1.5,
              color: AppColors.inkSecondary,
              pattern: StrokePattern.dashed(segments: const [7, 5]),
            ),
          ],
        ),
      ],
    );
  }
}
