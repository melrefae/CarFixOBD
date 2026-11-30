import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:automotive_scanner/core/utils/uds_response.dart';
import 'package:automotive_scanner/data/models/used_car_audit_models.dart';
import 'package:automotive_scanner/domain/services/safety_alarm_service.dart';
import 'package:automotive_scanner/l10n/gen/app_localizations.dart';
import 'package:automotive_scanner/presentation/providers/obd_state.dart';
import 'package:automotive_scanner/presentation/screens/diagnostic_assistant_screen.dart';
import 'package:automotive_scanner/presentation/screens/home_dashboard_screen.dart';
import 'package:automotive_scanner/presentation/screens/o2_cat_analyzer_screen.dart';

void main() {
  group('UdsResult', () {
    test('positive response is accepted', () {
      expect(UdsResult.evaluate('6E 01 40', 0x2E).isPositive, true);
      expect(UdsResult.evaluate('71 01 02 03', 0x31).isPositive, true);
    });
    test('negative response is a failure with NRC', () {
      final r = UdsResult.evaluate('7F 2E 31', 0x2E);
      expect(r.isPositive, false);
      expect(r.outcome, UdsOutcome.negative);
      expect(r.nrc, '31');
    });
    test('no data and not connected are failures', () {
      expect(UdsResult.evaluate('NO DATA', 0x31).isPositive, false);
      expect(UdsResult.evaluate('', 0x31).isPositive, false);
      expect(UdsResult.evaluate('ERROR: Not connected', 0x31).outcome, UdsOutcome.notConnected);
    });
  });

  group('Odometer cross-check', () {
    test('single reading cannot be verified', () {
      final r = OdometerCrossCheckResult.evaluate(ecm: 0, tcm: 0, abs: 0, cluster: 150000);
      expect(r.isRollbackSuspected, false);
      expect(r.verdictEn.startsWith('CANNOT VERIFY'), true);
    });
    test('two readings with a big gap are flagged', () {
      final r = OdometerCrossCheckResult.evaluate(ecm: 180000, tcm: 0, abs: 0, cluster: 120000);
      expect(r.isRollbackSuspected, true);
    });
    test('matching readings pass', () {
      final r = OdometerCrossCheckResult.evaluate(ecm: 120000, tcm: 120100, abs: 0, cluster: 120000);
      expect(r.isRollbackSuspected, false);
      expect(r.verdictEn.startsWith('VERIFIED'), true);
    });
  });

  group('UdsResult byte-aligned parsing', () {
    test('rejects nibble-boundary false positive inside payload', () {
      // Requesting 0x31 -> positive SID 0x71. Payload bytes 07 12 contain '71' across byte boundary.
      final r = UdsResult.evaluate('07 12 34', 0x31);
      expect(r.isPositive, false);
      expect(r.outcome, UdsOutcome.noResponse);
    });

    test('accepts ISO-TP framed positive response and 0x78 ResponsePending followed by positive reply', () {
      expect(UdsResult.evaluate('04 71 01 02 03', 0x31).isPositive, true);
      final pendingThenOk = UdsResult.evaluate('03 7F 31 78\r04 71 01 02 03', 0x31);
      expect(pendingThenOk.isPositive, true);
      expect(pendingThenOk.outcome, UdsOutcome.positive);
    });

    test('0x7F pending alone is negative NRC 78 not positive', () {
      final pendingOnly = UdsResult.evaluate('7F 31 78', 0x31);
      expect(pendingOnly.isPositive, false);
      expect(pendingOnly.outcome, UdsOutcome.negative);
      expect(pendingOnly.nrc, '78');
    });
  });

  group('PrePurchaseAuditScorecard honesty', () {
    test('N/A VIN never claims VIN match', () {
      final vin = VinIntegrityAudit.evaluate(
        targetVin: 'N/A',
        ecm: 'N/A',
        bcm: 'N/A',
        srs: 'N/A',
        tcm: 'N/A',
      );
      expect(vin.isVinMatched, false);
    });

    test('sparse unverified telemetry stays below Grade B and leaves unread trims as NaN', () {
      final sparse = PrePurchaseAuditScorecard.fromLiveVehicle(
        liveVin: 'N/A',
        liveClusterKm: 0,
        liveEcmKm: 0,
        distanceSinceClearedKm: 500,
        warmUpsSinceCleared: 10,
        engineRunTimeMinutes: 120,
        storedDtcCount: 0,
        stft: null,
        ltft: null,
        o2Voltage: null,
        batteryVolts: 12.4,
        bcmVin: 'N/A',
        srsVin: 'N/A',
        tcmVin: 'N/A',
      );
      expect(sparse.isTelemetryIncomplete, true);
      expect(sparse.drivetrainHealth.shortTermFuelTrimPercent.isNaN, true);
      expect(sparse.drivetrainHealth.longTermFuelTrimPercent.isNaN, true);
      expect(sparse.drivetrainHealth.catalyticO2DownstreamVoltage.isNaN, true);
      expect(sparse.drivetrainHealth.transmissionFluidTempC.isNaN, true);
      expect(sparse.overallScore, lessThan(60));
      expect(sparse.powertrainScore, lessThanOrEqualTo(25));
      expect(sparse.chassisAbsScore, lessThanOrEqualTo(20));
      expect(sparse.electronicsNetworkScore, lessThanOrEqualTo(20));
      expect(sparse.safetySrsScore, lessThanOrEqualTo(20));
      expect(sparse.emissionsCatalystScore, lessThanOrEqualTo(15));
    });
  });

  group('Widget UI truth-safety & localization', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    tearDown(() {
      SafetyAlarmService().evaluateSensors(
        coolantTemp: 88.0,
        batteryVoltage: 12.6,
        rpm: 800,
      );
    });

    Widget wrapScreen(ObdState state, Widget child) {
      return ChangeNotifierProvider<ObdState>.value(
        value: state,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale(state.isArabic ? 'ar' : 'en'),
          home: child,
        ),
      );
    }

    testWidgets('O2CatAnalyzerScreen shows --% and -- when O2 history is empty', (tester) async {
      final state = ObdState();
      addTearDown(state.dispose);
      state.setLanguage(arabic: false);

      await tester.pumpWidget(wrapScreen(state, const O2CatAnalyzerScreen()));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('--%'), findsOneWidget);
      expect(find.text('--'), findsWidgets);
      expect(find.text('95%'), findsNothing);
    });

    testWidgets('DiagnosticAssistantScreen starts unmeasured on Fuel Trims and Battery tabs', (tester) async {
      final state = ObdState();
      addTearDown(state.dispose);
      state.setLanguage(arabic: false);

      await tester.pumpWidget(wrapScreen(state, const DiagnosticAssistantScreen()));
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('No fuel trim readings captured yet. Capture live trims above or adjust sliders to evaluate.'),
        findsOneWidget,
      );

      await tester.tap(find.textContaining('Battery'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        find.text('No battery voltages sampled yet. Tap Start Sampling above or adjust sliders manually.'),
        findsOneWidget,
      );
    });

    testWidgets('HomeDashboardScreen localizes active SafetyAlarmService banner in Arabic', (tester) async {
      final state = ObdState();
      addTearDown(state.dispose);
      state.setLanguage(arabic: true);

      SafetyAlarmService().evaluateSensors(
        coolantTemp: 112.0,
        batteryVoltage: 12.6,
        rpm: 900,
      );

      await tester.pumpWidget(wrapScreen(state, const HomeDashboardScreen()));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('خطر: سخونة مفرطة في المحرك!'), findsWidgets);
    });
  });
}
