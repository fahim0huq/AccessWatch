// The wide-screen layout: the list beside the map, the open area drawn on it,
// the map controls, and the switch between wide and phone.
import 'package:accesswatch_mobile/data/bundle_repository.dart';
import 'package:accesswatch_mobile/data/models/enums.dart';
import 'package:accesswatch_mobile/l10n/app_localizations.dart';
import 'package:accesswatch_mobile/l10n/app_localizations_en.dart';
import 'package:accesswatch_mobile/l10n/app_localizations_pt.dart';
import 'package:accesswatch_mobile/screens/map_screen.dart';
import 'package:accesswatch_mobile/state/map_state.dart';
import 'package:accesswatch_mobile/state/providers.dart';
import 'package:accesswatch_mobile/state/route_view.dart';
import 'package:accesswatch_mobile/widgets/ui/floating_nav_bar.dart';
import 'package:accesswatch_mobile/widgets/wide/wide_area_list.dart';
import 'package:accesswatch_mobile/widgets/wide/wide_area_panel.dart';
import 'package:accesswatch_mobile/widgets/wide/wide_shell.dart';
import 'package:accesswatch_mobile/widgets/wide/wide_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  late AppBundle bundle;
  final AppLocalizations en = AppLocalizationsEn();
  final AppLocalizations pt = AppLocalizationsPt();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    bundle = await BundleRepository().load();
  });

  Future<void> pumpWide(
    WidgetTester tester, {
    double width = 1440,
    double height = 900,
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) => pumpApp(tester, bundle, width: width, height: height, textScale: textScale, locale: locale);

  ProviderContainer container(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(MapScreen)));

  MapCamera camera(WidgetTester tester) => tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera;

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)).hitTestable());
    await tester.pumpAndSettle();
  }

  testWidgets('the list sits beside the map, with a top bar and no bottom bar', (tester) async {
    await pumpWide(tester);
    expect(find.byType(WideTopBar), findsOneWidget);
    expect(find.byType(FloatingNavBar), findsNothing);
    expect(find.text(en.mapAreasCutOff(bundle.manifest.stats.pockets)), findsOneWidget);
    final list = tester.getRect(find.byType(WideAreaList));
    final map = tester.getRect(find.byType(FlutterMap));
    expect(map.left, greaterThanOrEqualTo(list.right));
    expect(map.right, 1440);
  });

  testWidgets('a row opens the area and draws its safest route; All areas goes back', (tester) async {
    await pumpWide(tester);
    final first = rankMissionsForTest(bundle).first.mission;
    await tapKey(tester, 'area-row-${first.pocketId}');
    expect(find.byType(WideAreaPanel), findsOneWidget);
    final state = container(tester);
    expect(state.read(selectedPocketIdProvider), first.pocketId);
    expect(state.read(selectedRouteProvider)?.routeType, RouteType.safest);
    expect(state.read(selectedRouteProvider)?.pocketId, first.pocketId);

    await tapKey(tester, 'all-areas');
    expect(find.byType(WideAreaList).hitTestable(), findsOneWidget);
    expect(state.read(selectedPocketIdProvider), isNull);
    expect(state.read(selectedRouteProvider), isNull);
  });

  testWidgets('a pin on the map opens the same area page', (tester) async {
    await pumpWide(tester);
    final first = rankMissionsForTest(bundle).first.mission;
    await tapKey(tester, 'area-pill-${first.pocketId}');
    expect(find.byType(WideAreaPanel), findsOneWidget);
    expect(container(tester).read(selectedPocketIdProvider), first.pocketId);
  });

  testWidgets('the filter keeps only its own areas', (tester) async {
    await pumpWide(tester, height: 1600);
    final boat = bundle.missions.where((m) => m.accessMode == AccessMode.boat);
    await tester.tap(find.text(en.filterBoatCount('${boat.length}')));
    await tester.pumpAndSettle();
    for (final m in bundle.missions) {
      expect(
        find.byKey(ValueKey('area-row-${m.pocketId}')),
        m.accessMode == AccessMode.boat ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('chips show and hide a layer; the zoom buttons zoom', (tester) async {
    await pumpWide(tester);
    final state = container(tester);
    expect(state.read(mapLayersProvider), isNot(contains(MapLayer.clinics)));
    await tapKey(tester, 'wide-chip-clinics');
    expect(state.read(mapLayersProvider), contains(MapLayer.clinics));
    await tapKey(tester, 'wide-chip-clinics');
    expect(state.read(mapLayersProvider), isNot(contains(MapLayer.clinics)));

    final before = camera(tester).zoom;
    await tester.tap(find.byTooltip(en.tooltipZoomIn));
    await tester.pumpAndSettle();
    expect(camera(tester).zoom, greaterThan(before));
  });

  testWidgets('the map stays in view on every page, and the language changes', (tester) async {
    await pumpWide(tester);
    for (final slot in ['care', 'watch', 'about', 'help']) {
      await tapKey(tester, 'top-$slot');
      expect(find.byType(FlutterMap).hitTestable(), findsOneWidget, reason: slot);
    }
    await tapKey(tester, 'top-language');
    await tester.tap(find.text(en.languagePortuguese).last);
    await tester.pumpAndSettle();
    expect(find.text(pt.mapAreasCutOff(bundle.manifest.stats.pockets)), findsOneWidget);
  });

  testWidgets('a narrower window falls back to the phone layout, and back', (tester) async {
    await pumpWide(tester);
    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpAndSettle();
    expect(find.byType(WideShell), findsNothing);
    expect(find.byType(FloatingNavBar), findsOneWidget);
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(find.byType(WideShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (width, height, scale, code) in [
    (1000.0, 540.0, 1.0, 'en'),
    (1000.0, 700.0, 2.0, 'pt'),
    (1440.0, 900.0, 2.0, 'en'),
  ]) {
    testWidgets('no overflow at ${width.toInt()}x${height.toInt()}, text x$scale, $code', (tester) async {
      await pumpWide(tester, width: width, height: height, textScale: scale, locale: Locale(code));
      expect(tester.takeException(), isNull);
      final first = rankMissionsForTest(bundle).first.mission;
      final row = find.byKey(ValueKey('area-row-${first.pocketId}'));
      // Large text can push the first row below the fold: the panel scrolls to it.
      final panel = find.descendant(of: find.byType(WideAreaList), matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(row, 100, scrollable: panel);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(WideAreaPanel), findsOneWidget);
      for (final slot in ['care', 'watch', 'about']) {
        await tester.ensureVisible(find.byKey(ValueKey('top-$slot')));
        await tapKey(tester, 'top-$slot');
        expect(tester.takeException(), isNull, reason: slot);
      }
    });
  }
}
