import 'dart:async';
import 'dart:io';

import 'package:accesswatch_mobile/data/bundle_repository.dart';
import 'package:accesswatch_mobile/data/models/enums.dart';
import 'package:accesswatch_mobile/data/my_spot.dart';
import 'package:accesswatch_mobile/l10n/app_localizations.dart';
import 'package:accesswatch_mobile/l10n/app_localizations_en.dart';
import 'package:accesswatch_mobile/screens/care_screen.dart';
import 'package:accesswatch_mobile/state/care_state.dart';
import 'package:accesswatch_mobile/state/location.dart';
import 'package:accesswatch_mobile/theme/app_theme.dart';
import 'package:accesswatch_mobile/widgets/care/care_result.dart';
import 'package:accesswatch_mobile/widgets/map/care_route_layer.dart';
import 'package:accesswatch_mobile/widgets/map/feature_layers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart' show Distance, LatLng;

import 'support/app_harness.dart';
import 'support/needs_boat_fixture.dart';

/// A GPS that tests control: counts listeners and sends positions on demand.
class FakeGps implements LocationSource {
  bool permitted;
  final _positions = StreamController<LatLng>.broadcast();

  FakeGps({this.permitted = false});

  bool get listening => _positions.hasListener;

  void send(LatLng p) => _positions.add(p);

  @override
  Future<bool> isPermitted() async => permitted;

  @override
  Future<LocationIssue?> prepare() async {
    permitted = true;
    return null;
  }

  @override
  Stream<LatLng> positions() => _positions.stream;
}

void main() {
  late AppBundle bundle;
  final AppLocalizations en = AppLocalizationsEn();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    bundle = await BundleRepository().load();
  });

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

  Future<void> standAt(WidgetTester tester, LatLng p) async {
    containerOf(tester).read(locationControllerProvider.notifier).setTestPosition(p);
    await tester.pumpAndSettle();
  }

  group('clinic list', () {
    testWidgets('shows all 7 clinics with their status from the bundle', (tester) async {
      await pumpApp(tester, bundle);
      await openTab(tester, en.tabFindCare);
      expect(find.text(en.allClinicsTitle('7')), findsOneWidget);
      expect(find.text(en.clinicReachable), findsNWidgets(7));
    });
  });

  group('my spot on real data', () {
    testWidgets('away from clinics: dry, nearest clinic by road, routes for each mode', (tester) async {
      await pumpApp(tester, bundle);
      await openTab(tester, en.tabFindCare);
      await standAt(tester, bundle.services.firstWhere((s) => s.name == 'Mercado de soweto').point);
      expect(find.text(en.testPositionBadge), findsOneWidget);
      expect(find.text(en.spotNotInFlood), findsOneWidget);
      expect(find.text(en.nearestClinicLabel), findsOneWidget);
      expect(find.text(en.needsBoatAny), findsNothing);
      for (final row in [en.byCar, en.byTruck, en.byFoot]) {
        expect(find.text(row), findsOneWidget);
      }
      expect(find.text(en.canReach), findsNWidgets(3));
      expect(find.text(en.showRouteOnMapLong), findsOneWidget);
    });

    testWidgets('at the depot, which shares a road point with a clinic: "already at the clinic", no route', (tester) async {
      await pumpApp(tester, bundle);
      await openTab(tester, en.tabFindCare);
      await standAt(tester, bundle.services.firstWhere((s) => s.type == ServiceType.aidDepot).point);
      expect(find.textContaining("You're already at"), findsWidgets);
      expect(find.text(en.canReach), findsNothing);
      // No zero-length route is offered for the map.
      expect(find.text(en.showRouteOnMapLong), findsNothing);
      expect(find.text(en.alreadyHereShort), findsWidgets);
    });

    testWidgets('Show on map draws the road route and its panel', (tester) async {
      await pumpApp(tester, bundle);
      await openTab(tester, en.tabFindCare);
      // Not the depot: it now sits at a clinic, which gives a route of length 0.
      await standAt(tester, bundle.services.firstWhere((s) => s.name == 'Mercado de soweto').point);
      await scrollTo(tester, find.text(en.showRouteOnMapLong));
      await tester.tap(find.text(en.showRouteOnMapLong));
      await tester.pumpAndSettle();
      expect(find.byType(FlutterMap), findsOneWidget);
      final layer = tester.widget<PolylineLayer<Object>>(
          find.descendant(of: find.byType(CareRouteLayer), matching: find.byType(PolylineLayer<Object>)));
      final route = containerOf(tester).read(careRouteOnMapProvider)!;
      // Every point is a road node, so the line follows roads.
      expect(layer.polylines.single.points, route.points);
      expect(route.points.length, route.clinicRoute.route.nodes.length);
      expect(find.textContaining('To '), findsWidgets);
      await tester.tap(find.byTooltip(en.clearRoute));
      await tester.pumpAndSettle();
      expect(find.byType(PolylineLayer<Object>).evaluate().where((e) => e.widget is PolylineLayer && (e.widget as PolylineLayer).polylines.any((p) => p.color == AppColors.careRoute)), isEmpty);
    });

    testWidgets('outside the mapped area: says so and does not route', (tester) async {
      await pumpApp(tester, bundle);
      await openTab(tester, en.tabFindCare);
      await standAt(tester, const LatLng(-25.9, 32.6));
      expect(find.text(en.spotOutside), findsOneWidget);
      expect(find.byType(CareResultCard), findsNothing);
      expect(containerOf(tester).read(careRoutesProvider).valueOrNull, isNull);
    });
  });

  group('sample spot', () {
    testWidgets('is a real market in the data, away from the depot, and gives a full answer', (tester) async {
      await pumpApp(tester, bundle);
      await openTab(tester, en.tabFindCare);
      final sample = containerOf(tester).read(sampleSpotProvider)!;
      expect(sample.type, ServiceType.market);
      expect(bundle.services, contains(sample));
      final depot = bundle.services.firstWhere((s) => s.type == ServiceType.aidDepot);
      expect(const Distance()(sample.point, depot.point), greaterThan(1000));
      await tester.tap(find.text(en.trySampleSpot(containerOf(tester).read(sampleSpotPlaceProvider)!)));
      await tester.pumpAndSettle();
      final state = containerOf(tester).read(locationControllerProvider);
      expect((state.isSample, state.isTestPosition), (true, false));
      expect(find.text(en.sampleNotice), findsOneWidget);
      expect(find.text(en.testPositionBadge), findsNothing);
      expect(find.text(en.nearestClinicLabel), findsOneWidget);
      expect(find.text(en.canReach), findsWidgets);
    });

    test('works in release builds: nothing about it waits for debug mode', () {
      final location = File('lib/state/location.dart').readAsStringSync();
      final body = location.substring(location.indexOf('void setSamplePosition'), location.indexOf('void _sync'));
      expect(body, isNot(contains('kDebugMode')));
      final screen = File('lib/screens/care_screen.dart').readAsStringSync();
      final button = screen.substring(screen.indexOf('if (sample != null && samplePlace != null)'), screen.indexOf('l.trySampleSpot('));
      expect(button, isNot(contains('kDebugMode')));
      // The debug-only long press is still debug-only.
      expect(location, contains('if (!kDebugMode) return;'));
    });

    testWidgets('GPS replaces the sample spot', (tester) async {
      final gps = FakeGps(permitted: true);
      await pumpApp(tester, bundle, overrides: [locationSourceProvider.overrideWithValue(gps)]);
      await openTab(tester, en.tabFindCare);
      await tester.tap(find.text(en.trySampleSpot(containerOf(tester).read(sampleSpotPlaceProvider)!)));
      await tester.pumpAndSettle();
      expect(find.text(en.sampleNotice), findsOneWidget);
      await tester.tap(find.text(en.useMyLocation));
      await tester.pumpAndSettle();
      expect(find.text(en.sampleNotice), findsNothing);
      gps.send(bundle.services.first.point);
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(locationControllerProvider).isSample, isFalse);
      expect(find.text(en.spotNotInFlood), findsOneWidget);
    });
  });

  group('needs a boat (TEST FIXTURE)', () {
    testWidgets('a clinic only deep water reaches says "needs a boat" and draws nothing', (tester) async {
      final fixture = needsBoatFixture(bundle);
      await pumpApp(tester, fixture.bundle);
      await openTab(tester, en.tabFindCare);
      expect(find.text(en.clinicInsidePocket('P01')), findsOneWidget);
      await standAt(tester, fixture.start);
      expect(find.text(en.needsBoatAny), findsWidgets);
      expect(find.text(en.needsBoatShort), findsOneWidget);
      expect(find.text(en.noRoadRoute), findsNWidgets(3));
      expect(find.text(en.showRouteOnMapLong), findsNothing);
      expect(containerOf(tester).read(careRouteOnMapProvider), isNull);
    });

    test('a spot more than 400 m from any road is not used', () {
      final fixture = needsBoatFixture(bundle);
      final far = analyzeSpot(fixture.bundle, fixture.farFromRoads);
      expect(far.insideBounds, isTrue);
      expect(far.usable, isFalse);
      expect(analyzeSpot(fixture.bundle, fixture.start).usable, isTrue);
      expect(maxSnapMetres, 400);
    });

    test('the fixture never reaches the app', () {
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
        expect(file.readAsStringSync(), isNot(contains('FIXTURE')), reason: file.path);
      }
    });
  });

  group('GPS', () {
    testWidgets('explains first, then runs only while Map or Care is on screen', (tester) async {
      final gps = FakeGps();
      await pumpApp(tester, bundle, overrides: [locationSourceProvider.overrideWithValue(gps)]);
      await openTab(tester, en.tabFindCare);
      await tester.tap(find.text(en.useMyLocation));
      await tester.pumpAndSettle();
      expect(find.text(en.locationWhyTitle), findsOneWidget);
      expect(gps.listening, isFalse);
      await tester.tap(find.text(en.locationContinue));
      await tester.pumpAndSettle();
      expect(gps.listening, isTrue);

      await openTab(tester, en.tabHelpFirst);
      expect(gps.listening, isFalse);
      await openTab(tester, en.tabMap);
      expect(gps.listening, isTrue);
      await openAbout(tester);
      expect(gps.listening, isFalse);
      await openTab(tester, en.tabFindCare);
      expect(gps.listening, isTrue);

      gps.send(bundle.services.first.point);
      await tester.pumpAndSettle();
      expect(find.text(en.spotNotInFlood), findsOneWidget);
      expect(find.text(en.testPositionBadge), findsNothing);
    });

    testWidgets('"Not now" leaves GPS off', (tester) async {
      final gps = FakeGps();
      await pumpApp(tester, bundle, overrides: [locationSourceProvider.overrideWithValue(gps)]);
      await openTab(tester, en.tabFindCare);
      await tester.tap(find.text(en.useMyLocation));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.locationNotNow));
      await tester.pumpAndSettle();
      expect(gps.listening, isFalse);
    });

    testWidgets('a long press on the map sets a labelled test position (debug build)', (tester) async {
      await pumpApp(tester, bundle, height: 844);
      await openTab(tester, en.tabMap);
      await tester.longPress(find.byType(FlutterMap));
      await tester.pumpAndSettle();
      final state = containerOf(tester).read(locationControllerProvider);
      expect(state.isTestPosition, isTrue);
      expect(find.byType(MyLocationLayer), findsOneWidget);
      await openTab(tester, en.tabFindCare);
      expect(find.text(en.testPositionBadge), findsOneWidget);
      expect(find.byType(CareScreen), findsOneWidget);
    });
  });
}
