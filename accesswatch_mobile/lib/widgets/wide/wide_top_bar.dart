// The top bar of the wide layout: the name, the pages, and the language.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../state/tour_state.dart';
import '../../theme/app_theme.dart';
import '../ui/floating_nav_bar.dart' show NavSlot;

class WideTopBar extends ConsumerWidget {
  final NavSlot current;
  final ValueChanged<NavSlot> onSelect;

  const WideTopBar({super.key, required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    // The list and the map are one page here, so both slots light the same item.
    final shown = current == NavSlot.map ? NavSlot.help : current;
    Widget item(NavSlot slot, String word, {Key? target}) {
      final on = slot == shown;
      return Semantics(
        key: target,
        selected: on,
        child: TextButton(
          key: ValueKey('top-${slot.name}'),
          onPressed: () => onSelect(slot),
          style: TextButton.styleFrom(
            backgroundColor: on ? AppColors.brandTint : Colors.transparent,
            foregroundColor: on ? AppColors.brandText : AppColors.inkSecondary,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(word),
        ),
      );
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/app_icon.png', width: 32, height: 32, excludeFromSemantics: true),
            ),
            const SizedBox(width: 12),
            Text(l.appName, style: text.titleMedium),
            const SizedBox(width: 28),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 4,
                  children: [
                    item(NavSlot.help, l.tabHelpFirst),
                    item(NavSlot.care, l.tabFindCare, target: TourTargets.careTab),
                    item(NavSlot.watch, l.tabWatch, target: TourTargets.watchingPill),
                    item(NavSlot.about, l.tabAbout),
                  ],
                ),
              ),
            ),
            const _LanguageMenu(),
          ],
        ),
      ),
    );
  }
}

class _LanguageMenu extends ConsumerWidget {
  const _LanguageMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final names = {'en': l.languageEnglish, 'pt': l.languagePortuguese};
    final now = ref.watch(localeProvider).languageCode;
    return PopupMenuButton<String>(
      key: const ValueKey('top-language'),
      tooltip: l.language,
      initialValue: now,
      onSelected: (code) => ref.read(localeProvider.notifier).state = Locale(code),
      itemBuilder: (_) => [for (final e in names.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSizes.tap),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const Icon(Icons.language_rounded, size: 20, color: AppColors.inkSecondary),
            Text(names[now] ?? now, style: Theme.of(context).textTheme.labelLarge!.copyWith(color: AppColors.ink)),
            const Icon(Icons.arrow_drop_down_rounded, color: AppColors.inkSecondary),
          ],
        ),
      ),
    );
  }
}
