// One area in the side panel: the route in, the water on the way, and what the
// people there can no longer reach. The map beside it shows the same area.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/enums.dart';
import '../../data/verify_notes.dart';
import '../../l10n/app_localizations.dart';
import '../../router.dart';
import '../../screens/area_screen.dart' show rankedArea, sureWord;
import '../../state/mission_state.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import '../../utils/labels.dart';
import '../area/area_sections.dart' show depotNoteFor, riskChipText, riskTone;
import '../mission_detail_sections.dart' show showAlertDialog;
import '../ui/kit.dart';
import '../ui/mode_look.dart';
import 'wide_area_list.dart' show WidePanelFooter;

class WideAreaPanel extends ConsumerWidget {
  final String pocketId;

  const WideAreaPanel({super.key, required this.pocketId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = Fmt.of(context);
    final text = Theme.of(context).textTheme;
    final ranked = rankedArea(ref, pocketId);
    final back = Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const ValueKey('all-areas'),
        onPressed: () => context.go(AppRoutes.help),
        icon: const Icon(Icons.arrow_back_rounded),
        label: Text(l.allAreas),
      ),
    );
    if (ranked == null) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: [
            back,
            Padding(padding: const EdgeInsets.all(20), child: Text(l.missionNotFound(pocketId))),
          ],
        ),
      );
    }
    final m = ranked.mission;
    final r = m.safest;
    final muted = text.bodySmall!;
    final depotNote = depotNoteFor(l, ref.watch(loadedBundleProvider).manifest.qualityFlags);
    final cutOff = m.lostServices.isNotEmpty;
    String service(ServiceLink s) => s == ServiceLink.aidDepotLink ? l.serviceDepotLinkPlain : l.serviceLink(s);
    final services = [
      if (cutOff)
        for (final s in m.lostServices)
          s.previousMinutes == null
              ? service(s.service)
              : '${service(s.service)}, ${l.lostWasMinutes(fmt.count(s.previousMinutes!))}'
      else
        for (final s in m.limitedServices) service(s),
    ];
    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: text.labelMedium!.copyWith(color: AppColors.inkSecondary)),
          ),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 0), child: back),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(l.areaName(ranked, ref.watch(rankedMissionsProvider)), style: text.headlineSmall),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.populationEstimate(fmt.count(m.population)),
                        style: text.bodyLarge!.copyWith(color: AppColors.inkSecondary),
                      ),
                      const SizedBox(height: 12),
                      ModeChip(mode: m.accessMode),
                    ],
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      section(l.safestRouteTitle, [
                        Text(l.routeDistanceTime(fmt.km(r.distanceKm), fmt.minutes(r.timeMin)), style: text.titleLarge),
                        if (m.boatLegKm > 0) Text(l.routeByWater(fmt.km(m.boatLegKm)), style: muted),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusChip(
                              icon: Icons.speed_rounded,
                              label: riskChipText(l, r.riskLevel),
                              tone: riskTone(r.riskLevel),
                            ),
                            if (r.uncertainBridges > 0)
                              StatusChip(
                                icon: Icons.fort_rounded,
                                label: l.routeCheckBridges(r.uncertainBridges),
                                tone: Tone.notice,
                              ),
                          ],
                        ),
                      ]),
                      section(l.waterDepthTitle, [
                        Text(
                          m.meanDepthM == null || m.maxDepthM == null
                              ? l.waterDepthUnknown
                              : l.depthShort(fmt.oneDecimal(m.meanDepthM!), fmt.oneDecimal(m.maxDepthM!)),
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(l.depthSourceNote, style: muted),
                      ]),
                      if (services.isNotEmpty)
                        section(cutOff ? l.lostTitle : l.harderTitle, [
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final s in services)
                                StatusChip(
                                  icon: cutOff ? Icons.block_rounded : Icons.warning_amber_rounded,
                                  label: s,
                                  tone: cutOff ? Tone.danger : Tone.notice,
                                ),
                            ],
                          ),
                        ]),
                      const SizedBox(height: 20),
                      const Divider(),
                      NavRow(
                        icon: Icons.fact_check_rounded,
                        title: l.checkOnGround(fmt.count(verifyNotesFor(m).length)),
                        onTap: () => context.push(AppRoutes.areaChecks(pocketId)),
                      ),
                      NavRow(
                        icon: Icons.insights_rounded,
                        title: l.howSure(sureWord(l, m.confidence)),
                        onTap: () => context.push(AppRoutes.areaSure(pocketId)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          WidePanelFooter(
            button: BigButton(
              icon: Icons.share_rounded,
              label: l.shareAlert,
              onPressed: () => showAlertDialog(context, ref, ranked),
            ),
            note: depotNote,
            onNote: () => context.go(AppRoutes.about),
          ),
        ],
      ),
    );
  }
}
