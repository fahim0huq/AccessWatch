// What floats on the wide map, placed where web maps usually have it: layer
// chips on top, map buttons on the right, the legend at the bottom left.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../state/map_state.dart';
import '../../state/route_view.dart';
import '../../state/tour_state.dart';
import '../../theme/app_theme.dart';
import '../map/care_route_layer.dart';
import '../map/full_screen_map.dart';
import '../map/layer_chips.dart';
import '../map/layers_sheet.dart';
import '../map/map_overlay.dart' show mapOverlayMaxTextScale;
import '../map/routes_panel.dart';
import 'wide_legend.dart';

class WideMapControls extends ConsumerWidget {
  final VoidCallback onLocate, onFit;
  final ValueChanged<double> onZoom;

  const WideMapControls({super.key, required this.onLocate, required this.onFit, required this.onZoom});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final full = ref.watch(mapFullScreenProvider);
    void layers() => showLayersSheet(
      context,
      onRoutes: () {
        Navigator.pop(context);
        showRoutesPanel(context);
      },
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: mapOverlayMaxTextScale,
      child: Stack(
        children: [
          Positioned(
            left: 16,
            top: 12,
            right: 76,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Chips(key: TourTargets.chipRow),
                const SizedBox(height: 8),
                const SizedBox(width: 360, child: CareRoutePanel()),
              ],
            ),
          ),
          Positioned(
            right: 16,
            top: 16,
            child: _ButtonGroup([
              (Icons.layers_rounded, l.layersButton, layers),
              (
                full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                full ? l.exitFullScreen : l.fullScreen,
                () => setMapFullScreen(ref, !full),
              ),
            ]),
          ),
          Positioned(
            right: 16,
            bottom: 36,
            child: Column(
              spacing: 10,
              children: [
                _ButtonGroup([
                  (Icons.my_location_rounded, l.tooltipLocate, onLocate),
                  (Icons.fit_screen_rounded, l.tooltipFit, onFit),
                ]),
                _ButtonGroup([
                  (Icons.add_rounded, l.tooltipZoomIn, () => onZoom(1)),
                  (Icons.remove_rounded, l.tooltipZoomOut, () => onZoom(-1)),
                ]),
              ],
            ),
          ),
          const Positioned(left: 16, bottom: 36, child: WideLegend()),
        ],
      ),
    );
  }
}

/// White pills with an icon and a word, as on other web maps.
class _Chips extends ConsumerWidget {
  const _Chips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final layers = ref.watch(mapLayersProvider);
    // An open area shows its route even with the routes layer off.
    final oneRoute = ref.watch(selectedRouteProvider) != null;
    return Wrap(
      spacing: 8,
      children: [
        for (final chip in layerChips)
          _chip(
            context,
            chip,
            chip.label(l),
            on: layers.contains(chip.layer) || (chip.layer == MapLayer.routes && oneRoute),
            onTap: (on) {
              ref.read(mapLayersProvider.notifier).setVisible(chip.layer, !on);
              if (chip.layer == MapLayer.routes) ref.read(selectedRouteProvider.notifier).state = null;
            },
          ),
      ],
    );
  }

  Widget _chip(
    BuildContext context,
    LayerChipSpec chip,
    String word, {
    required bool on,
    required ValueChanged<bool> onTap,
  }) {
    final color = on ? AppColors.brandText : AppColors.ink;
    return Semantics(
      button: true,
      toggled: on,
      label: word,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('wide-chip-${chip.layer.name}'),
        onTap: () => onTap(on),
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: AppSizes.tap,
          child: Center(
            widthFactor: 1,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: on ? AppColors.brandTint : AppColors.surface,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: on ? AppColors.brand : Colors.transparent, width: 1.5),
                boxShadow: AppShadows.map,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  // A check as well as the tint: never colour alone.
                  Icon(on ? Icons.check_rounded : layerIcon(chip.layer), size: 18, color: color),
                  Text(word, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: color)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Square map buttons joined in one white card.
class _ButtonGroup extends StatelessWidget {
  final List<(IconData, String, VoidCallback)> buttons;

  const _ButtonGroup(this.buttons);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), boxShadow: AppShadows.map),
    child: Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icon, tip, onPressed) in buttons)
            IconButton(
              tooltip: tip,
              onPressed: onPressed,
              icon: Icon(icon),
              style: IconButton.styleFrom(foregroundColor: AppColors.ink, shape: const RoundedRectangleBorder()),
            ),
        ],
      ),
    ),
  );
}
