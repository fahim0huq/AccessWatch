// The wide-screen frame: the top bar, the side panel with the open page, and
// the map, which stays in view on every page.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../screens/map_screen.dart';
import '../../state/map_state.dart';
import '../../state/providers.dart';
import '../../state/route_view.dart';
import '../../theme/app_theme.dart';
import '../ui/floating_nav_bar.dart' show NavSlot;
import 'wide.dart';
import 'wide_top_bar.dart';

class WideShell extends ConsumerStatefulWidget {
  /// The open page.
  final Widget panel;

  /// The area whose page is open, or null. The map follows it.
  final String? areaId;
  final NavSlot current;
  final ValueChanged<NavSlot> onSelect;

  const WideShell({
    super.key,
    required this.panel,
    required this.areaId,
    required this.current,
    required this.onSelect,
  });

  @override
  ConsumerState<WideShell> createState() => _WideShellState();
}

class _WideShellState extends ConsumerState<WideShell> {
  @override
  void initState() {
    super.initState();
    if (widget.areaId != null) _follow();
  }

  @override
  void didUpdateWidget(WideShell old) {
    super.didUpdateWidget(old);
    if (old.areaId != widget.areaId) _follow();
  }

  /// Shows the open area and its safest route on the map, or everything again.
  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final bundle = ref.read(loadedBundleProvider);
    final id = bundle.pockets.any((p) => p.id == widget.areaId) ? widget.areaId : null;
    ref.read(highlightedRouteProvider.notifier).state = null;
    ref.read(selectedRouteProvider.notifier).state = bundle.routes
        .where((r) => r.pocketId == id && r.routeType == RouteType.safest)
        .firstOrNull;
    ref.read(selectedPocketIdProvider.notifier).state = id;
  });

  @override
  Widget build(BuildContext context) {
    final full = ref.watch(mapFullScreenProvider) || ref.watch(presentationModeProvider);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          if (!full) WideTopBar(current: widget.current, onSelect: widget.onSelect),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Kept while hidden, so leaving full screen returns to the same page.
                Offstage(
                  offstage: full,
                  child: Container(
                    width: widePanelWidth * scale,
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: AppColors.line)),
                    ),
                    child: widget.panel,
                  ),
                ),
                const Expanded(child: MapScreen()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
