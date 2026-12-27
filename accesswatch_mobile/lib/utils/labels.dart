// Translated labels and locale-aware number and date text for bundle values.
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../data/mission_ranking.dart';
import '../data/models/enums.dart';
import '../data/models/mission.dart';
import '../data/models/quality.dart';
import '../data/models/manifest.dart';
import '../data/models/service_point.dart';
import '../l10n/app_localizations.dart';

extension BundleLabels on AppLocalizations {
  String accessMode(AccessMode mode) => switch (mode) {
        AccessMode.normalVehicle => accessNormalVehicle,
        AccessMode.highClearanceTruck => accessHighClearanceTruck,
        AccessMode.onFoot => accessOnFoot,
        AccessMode.boat => accessBoat,
      };

  String pocketStatus(PocketStatus status) => switch (status) {
        PocketStatus.cutOff => statusCutOff,
        PocketStatus.difficult => statusDifficult,
      };

  String depthClass(DepthClass depth) => switch (depth) {
        DepthClass.dry => depthDry,
        DepthClass.shallow => depthShallow,
        DepthClass.medium => depthMedium,
        DepthClass.deep => depthDeep,
        DepthClass.unknown => depthUnknown,
      };

  String riskLevel(RiskLevel level) => switch (level) {
        RiskLevel.low => levelLow,
        RiskLevel.medium => levelMedium,
        RiskLevel.high => levelHigh,
      };

  /// Its own words: "confiança" is feminine in Portuguese.
  String confidence(Confidence level) => switch (level) {
        Confidence.low => confLow,
        Confidence.medium => confMedium,
        Confidence.high => confHigh,
      };

  String serviceLink(ServiceLink link) => switch (link) {
        ServiceLink.clinic => serviceClinic,
        ServiceLink.market => serviceMarket,
        ServiceLink.shelter => serviceShelter,
        ServiceLink.aidDepotLink => serviceAidDepotLink,
      };

  String serviceList(Iterable<ServiceLink> links) => links.map(serviceLink).join(', ');

  /// Limits of a depth class from the manifest; null for dry and unknown.
  String? depthRange(DepthClass depth, DepthClasses limits, Fmt fmt) => switch (depth) {
        DepthClass.shallow => depthBelow(fmt.limit(limits.shallowMaxM)),
        DepthClass.medium => depthBetween(fmt.limit(limits.mediumMinM), fmt.limit(limits.mediumMaxM)),
        DepthClass.deep => depthAbove(fmt.limit(limits.deepMinM)),
        DepthClass.dry || DepthClass.unknown => null,
      };

  String serviceType(ServiceType type) => switch (type) {
        ServiceType.clinic => legendClinic,
        ServiceType.market => legendMarket,
        ServiceType.shelter => legendShelter,
        ServiceType.aidDepot => legendDepot,
      };

  /// The record's name, or a translated fallback when it has none.
  /// The depot's name in the data is English text, so it always uses the fallback.
  String serviceName(ServicePoint s) =>
      s.name.isEmpty || s.type == ServiceType.aidDepot ? serviceType(s.type) : s.name;

  String clinicStatus(ClinicStatus status, String? pocketId) => switch (status) {
        ClinicStatus.reachable => clinicReachable,
        ClinicStatus.accessFlooded => clinicAccessFlooded,
        ClinicStatus.insidePocket => clinicInsidePocket(pocketId ?? ''),
      };

  /// `north-west` in the data becomes the `northwest` case in the ARB files.
  String missionTitle(Mission m) => pocketTitle(m.directionFromPlace.replaceAll('-', ''), m.nearestPlace);

  /// All the reasons in one sentence, built only from the card's fields.
  String whyFlaggedText(Mission m) {
    final mode = accessMode(m.accessMode);
    final depth = depthClass(m.maxDepthClass);
    if (m.accessStatus == PocketStatus.cutOff) {
      return whyCutOff(serviceList(m.lostServices.map((s) => s.service)), mode, depth);
    }
    return whyDifficult(serviceList(m.limitedServices), mode, depth);
  }

  String warningShort(QualityFlag flag) => switch (flag) {
        QualityFlag.nisarBeta => warnShortNisarBeta,
        QualityFlag.depotAutoSelected => warnShortDepotAutoSelected,
        QualityFlag.validationChosenByProductOrder => warnShortValidationProductOrder,
        QualityFlag.classifierCalibratedOnEms => warnShortClassifierCalibrated,
        QualityFlag.depotAssumed => warnShortDepotAssumed,
      };

  /// One plain sentence per flag, for the summary at the top of About.
  String warningPlain(QualityFlag flag) => switch (flag) {
        QualityFlag.nisarBeta => plainNisarBeta,
        QualityFlag.depotAutoSelected => plainDepotAutoSelected,
        QualityFlag.validationChosenByProductOrder => plainValidationProductOrder,
        QualityFlag.classifierCalibratedOnEms => plainClassifierCalibrated,
        QualityFlag.depotAssumed => plainDepotAssumed,
      };

  String warningFull(QualityFlag flag, Manifest manifest, Quality quality, Fmt fmt) => switch (flag) {
        QualityFlag.nisarBeta => warnNisarBeta,
        QualityFlag.depotAutoSelected => warnDepotAutoSelected,
        QualityFlag.validationChosenByProductOrder =>
          warnValidationProductOrder(fmt.oneDecimal(manifest.dates.emsHoursAfterNisar)),
        QualityFlag.classifierCalibratedOnEms =>
          warnClassifierCalibrated(fmt.score(quality.classifierCvIou), fmt.score(quality.thresholdMapIou)),
        QualityFlag.depotAssumed => warnDepotAssumed,
      };

  /// The area's name; with its number when another area has the same name.
  String areaName(RankedMission r, List<RankedMission> all) {
    final base = missionTitle(r.mission);
    final shared = all.any((o) => o.mission.pocketId != r.mission.pocketId && missionTitle(o.mission) == base);
    return shared ? areaNameNumbered(base, '${r.rank}') : base;
  }

  /// "A", "A and B", "A, B and C".
  String placeList(Iterable<String> places) {
    final list = places.toList();
    if (list.length < 2) return list.join();
    return placesAnd(list.sublist(0, list.length - 1).join(', '), list.last);
  }

  /// What the route numbers rest on; the depot clause follows the data's own flags.
  String routesNote(Set<QualityFlag> flags) => flags.contains(QualityFlag.depotAutoSelected)
      ? routesIllustrative
      : flags.contains(QualityFlag.depotAssumed)
      ? routesIllustrativeAssumed
      : routesIllustrativePlain;
}

/// A modelled count shown as "about": to the nearest 100 from a thousand, else the nearest 10.
int roundForDisplay(int count) {
  final step = count >= 1000 ? 100 : (count >= 100 ? 10 : 1);
  return (count / step).round() * step;
}

/// Numbers and dates in the current language (0,56 in Portuguese, 0.56 in English).
class Fmt {
  final String _locale;

  const Fmt(this._locale);

  factory Fmt.of(BuildContext context) => Fmt(Localizations.localeOf(context).toString());

  String count(num value) => NumberFormat.decimalPattern(_locale).format(value);
  String km(num value) => NumberFormat('0.00', _locale).format(value);
  String limit(num value) => NumberFormat('0.0#', _locale).format(value);
  String term(num value) => NumberFormat('0.000', _locale).format(value);
  String score(num value) => NumberFormat('0.00', _locale).format(value);
  String oneDecimal(num value) => NumberFormat('0.0', _locale).format(value);
  String minutes(num value) => NumberFormat('0', _locale).format(value);
  String percent(num fraction) => NumberFormat('0', _locale).format(fraction * 100);

  /// Dates in the bundle are UTC and are shown as UTC dates.
  String date(DateTime utc) => DateFormat.yMMMd(_locale).format(utc.toUtc());
  String monthYear(DateTime utc) => DateFormat.yMMMM(_locale).format(utc.toUtc());
}
