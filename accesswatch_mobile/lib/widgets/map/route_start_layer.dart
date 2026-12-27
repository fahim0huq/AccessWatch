// The aid depot at the start of a chosen route, named as the data's flags have it.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import 'feature_layers.dart' show serviceIcon;
import 'layers_sheet.dart' show depotLayerName;

class RouteStartLayer extends ConsumerWidget {
  const RouteStartLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bundle = ref.watch(loadedBundleProvider);
    final name = depotLayerName(AppLocalizations.of(context)!, bundle.manifest.qualityFlags);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return MarkerLayer(
      markers: [
        for (final depot in bundle.services.where((s) => s.type == ServiceType.aidDepot))
          Marker(
            point: depot.point,
            width: 200 * scale,
            // The icon is centred on the depot, with its name under it.
            height: 36 + 2 * 26 * scale,
            child: IgnorePointer(
              child: Column(
                children: [
                  SizedBox(height: 26 * scale),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.ink,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.surface, width: 2.5),
                    ),
                    child: Icon(serviceIcon(ServiceType.aidDepot), size: 20, color: AppColors.surface),
                  ),
                  Flexible(
                    child: Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(6)),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
