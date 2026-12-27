import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import '../state/connectivity.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../state/map_state.dart';
import '../state/tour_state.dart';
import '../state/watch_state.dart';
import '../widgets/data_status.dart';
import '../widgets/tour/tour_overlay.dart';
import '../widgets/ui/floating_nav_bar.dart';
import '../widgets/wide/wide.dart';
import '../widgets/wide/wide_shell.dart';

/// Shows [child] only once the data has loaded, so no screen ever has to
/// handle a missing bundle.
class BundleGate extends ConsumerWidget {
  final Widget child;

  const BundleGate({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    return ref
        .watch(bundleProvider)
        .when(
          loading: () => _Message(
            icon: const CircularProgressIndicator(color: AppColors.brand),
            text: l.loadingData,
          ),
          error: (error, _) => _Message(
            icon: const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 40),
            text: l.loadError,
            action: FilledButton(onPressed: () => ref.invalidate(bundleProvider), child: Text(l.retry)),
          ),
          data: (_) => child,
        );
  }
}

/// The five slots of the floating bar: Map, Who needs help, Watch, Find care, About.
class MainNavigationScreen extends ConsumerWidget {
  final StatefulNavigationShell shell;

  /// The area whose page is open, or null.
  final String? areaId;

  const MainNavigationScreen({super.key, required this.shell, this.areaId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(onlineProvider).valueOrNull == false;
    final hideBar =
        ref.watch(presentationModeProvider) || ref.watch(mapFullScreenProvider) || ref.watch(mapSelectingProvider);
    // The tour starts once, the first time the Map shows after the safety screen.
    if (shell.currentIndex == NavSlot.map.index) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(tourProvider.notifier).maybeAutoStart());
    }
    if (isWide(context)) {
      return BundleGate(
        child: Stack(
          children: [
            Column(
              children: [
                const OfflineBanner(),
                Expanded(
                  child: WideShell(
                    panel: shell,
                    areaId: areaId,
                    current: NavSlot.values[shell.currentIndex],
                    onSelect: (slot) => shell.goBranch(slot.index, initialLocation: true),
                  ),
                ),
              ],
            ),
            const Positioned.fill(child: TourOverlay()),
          ],
        ),
      );
    }
    return BundleGate(
      child: Stack(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(gradient: AppGradients.page),
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Column(
                children: [
                  const OfflineBanner(),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      // The banner already sits below the status bar.
                      removeTop: offline,
                      child: shell,
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: hideBar
                  ? null
                  : FloatingNavBar(
                      current: NavSlot.values[shell.currentIndex],
                      onSelect: (slot) => shell.goBranch(slot.index, initialLocation: slot.index == shell.currentIndex),
                    ),
            ),
          ),
          const Positioned.fill(child: TourOverlay()),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final Widget icon;
  final String text;
  final Widget? action;

  const _Message({required this.icon, required this.text, this.action});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    ),
  );
}
