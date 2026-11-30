import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:automotive_scanner/core/constants/feature_status.dart';
import 'package:automotive_scanner/data/models/dtc_model.dart';
import 'package:automotive_scanner/data/models/flight_record_model.dart';
import 'package:automotive_scanner/data/models/inspection_report.dart';
import 'package:automotive_scanner/data/models/workshop_records.dart';
import 'package:automotive_scanner/data/repositories/workshop_backup.dart';
import 'package:automotive_scanner/data/repositories/workshop_database.dart';
import 'package:automotive_scanner/data/repositories/workshop_store.dart';
import 'package:automotive_scanner/domain/analyzers/drive_cycle_guide.dart';
import 'package:automotive_scanner/domain/services/job_card_pdf_service.dart';
import 'package:automotive_scanner/domain/services/verified_command_registry.dart';
import 'package:automotive_scanner/l10n/gen/app_localizations.dart';
import 'package:automotive_scanner/presentation/providers/obd_state.dart';
import 'package:automotive_scanner/presentation/screens/customer_dispatch_hub_screen.dart';
import 'package:automotive_scanner/presentation/screens/workshop_shell_screen.dart';
import 'package:automotive_scanner/presentation/widgets/dtc_card_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('JobCard preVsPostDiff, payment math, VIN carKey, and PDF with verification block', () async {
    final job = JobCard(
      id: 'job99',
      vin: ' 1hgcr2f83ha029418 ',
      plate: 'ABC 123',
      customer: 'Tarek',
      phone: '01001234567',
      vehicle: 'Honda Accord 2017',
      items: [JobLineItem(description: 'Ignition Coil', qty: 1, unitPrice: 1200)],
      paidAmount: 500,
      paymentMethod: 'instapay',
      approvalNote: 'Approved by WhatsApp',
      approvedAt: DateTime(2026, 11, 30, 14, 15),
      preScan: ScanSnapshot(
        timestamp: DateTime(2026, 11, 30, 12, 0),
        vin: '1HGCR2F83HA029418',
        dtcs: ['P0301', 'P0171'],
        milOn: true,
      ),
      postScan: ScanSnapshot(
        timestamp: DateTime(2026, 11, 30, 16, 0),
        vin: '1HGCR2F83HA029418',
        dtcs: ['P0171'],
        milOn: false,
      ),
    );

    expect(job.carKey, 'VIN:1HGCR2F83HA029418');
    expect(job.balanceDue, closeTo(700, 1e-9));
    expect(job.isPaid, isFalse);

    final diff = job.preVsPostDiff()!;
    expect(diff.resolvedDtcs, ['P0301']);
    expect(diff.remainingDtcs, ['P0171']);
    expect(diff.milCleared, isTrue);

    final roundTrip = JobCard.fromJson(job.toJson());
    expect(roundTrip.paidAmount, 500);
    expect(roundTrip.paymentMethod, 'instapay');
    expect(roundTrip.preScan!.dtcs, ['P0301', 'P0171']);
    expect(roundTrip.postScan!.dtcs, ['P0171']);

    final pdf = await JobCardPdfService.build(roundTrip, invoice: true);
    expect(pdf.length, greaterThan(1000));
  });

  test('WorkshopStore seeds starter catalog, persists reminders, and finds active job by VIN', () async {
    final catalog = await WorkshopStore.catalog();
    expect(catalog.length, greaterThanOrEqualTo(5));

    final openJob = JobCard(
      id: 'jopen',
      vin: '1HGCR2F83HA029418',
      plate: 'XYZ 999',
      status: JobStatus.inProgress,
    );
    final deliveredJob = JobCard(
      id: 'jdone',
      vin: '1HGCR2F83HA029418',
      status: JobStatus.delivered,
    );
    await WorkshopStore.saveJob(deliveredJob);
    await WorkshopStore.saveJob(openJob);

    final matched = await WorkshopStore.activeJobForVehicle(vin: '1HGCR2F83HA029418');
    expect(matched?.id, 'jopen');

    await WorkshopStore.saveReminder(
      ServiceReminder(
        id: 'rem1',
        jobId: 'jopen',
        customer: 'Mina',
        plate: 'XYZ 999',
        serviceTitle: 'Oil Service',
        dueOdometerKm: 125000,
        dueDate: DateTime.now().add(const Duration(days: 3)),
      ),
    );
    final rems = await WorkshopStore.reminders();
    expect(rems.single.isDueSoon, isTrue);
    expect(rems.single.dueOdometerKm, 125000);
  });

  test('WorkshopBackup preserves catalog, reminders, and savedReports round trip', () async {
    await WorkshopStore.saveCatalogItem(
      ServiceCatalogItem(id: 'custom_1', name: 'AC Recharge', isLabour: true, defaultPrice: 850),
    );
    await WorkshopStore.saveReminder(
      ServiceReminder(id: 'rem_bk', serviceTitle: 'Brake Fluid Flush'),
    );
    await WorkshopDatabase.saveReport(
      InspectionReport(
        id: 'rep_bk',
        plateNumber: 'CAI 11',
        vin: 'JN1BA11S000000001',
        customerName: 'Samir',
        customerPhone: '01112223344',
        vehicleMakeModel: 'Nissan Sunny',
        timestamp: DateTime(2026, 11, 30),
        batteryVoltage: 12.6,
        milStatusOn: false,
        dtcsFound: const [],
        liveSensorsSnapshot: const {},
        mechanicNotes: 'Clean',
      ),
    );

    final encoded = jsonEncode(await WorkshopBackup.buildJson());
    SharedPreferences.setMockInitialValues({});
    await WorkshopBackup.importJson(encoded);

    final cat = await WorkshopStore.catalog();
    expect(cat.any((c) => c.id == 'custom_1' && c.defaultPrice == 850), isTrue);
    expect((await WorkshopStore.reminders()).single.id, 'rem_bk');
    expect((await WorkshopDatabase.savedReports()).single.id, 'rep_bk');
  });

  test('VerifiedCommandRegistry blocks unverified commands and DriveCycleGuide/FlightAnomalyMarker work', () async {
    const sampleJson = '''
    [
      {"id":"unv","brand":"Nissan","modelPattern":"Sunny","yearMin":2012,"yearMax":2026,"subsystem":"ABS","kind":"module_read","ecuAddress":"740","rxFilter":"760","requestBytes":"1902FF","expectedPrefix":"5902","status":"unverified","evidenceFile":""},
      {"id":"ver","brand":"Nissan","modelPattern":"Sunny","yearMin":2012,"yearMax":2026,"subsystem":"SRS","kind":"module_read","ecuAddress":"7D2","rxFilter":"7DA","requestBytes":"1902FF","expectedPrefix":"5902","status":"verified","evidenceFile":"docs/verification/srs/sunny.md"}
    ]
    ''';

    final verified = await VerifiedCommandRegistry.verifiedFor(
      make: 'Nissan',
      model: 'Sunny N17',
      year: 2020,
      jsonOverride: sampleJson,
    );
    expect(verified.map((e) => e.id).toList(), ['ver']);
    expect(kTrustUnverifiedDids, isFalse);

    final dc = DriveCycleGuide.forIncompleteNames(['Catalyst Monitor', 'EVAP System']);
    expect(dc.map((d) => d.monitorKey).toList(), ['catalyst', 'evap']);

    final session = FlightRecordingSession(
      id: 'fl1',
      vehicleTitle: 'Test Car',
      recordedAt: DateTime(2026, 11, 30),
      frames: const [
        FlightTelemetryFrame(timestampMs: 0, speed: 40, rpm: 2000, coolantTemp: 90, batteryVoltage: 14.1, mapKpa: 50, throttlePercent: 20, stft: 2, ltft: 1, o2B1S1: 0.5, o2B1S2: 0.6),
        FlightTelemetryFrame(timestampMs: 5000, speed: 60, rpm: 2500, coolantTemp: 106, batteryVoltage: 14.0, mapKpa: 70, throttlePercent: 40, stft: 2, ltft: 1, o2B1S1: 0.5, o2B1S2: 0.6),
        FlightTelemetryFrame(timestampMs: 10000, speed: 50, rpm: 2100, coolantTemp: 92, batteryVoltage: 14.0, mapKpa: 55, throttlePercent: 25, stft: 10, ltft: 9, o2B1S1: 0.5, o2B1S2: 0.6),
        FlightTelemetryFrame(timestampMs: 15000, speed: 55, rpm: 2200, coolantTemp: 91, batteryVoltage: 11.7, mapKpa: 52, throttlePercent: 22, stft: 1, ltft: 1, o2B1S1: 0.5, o2B1S2: 0.6),
      ],
    );
    expect(session.anomalyMarkers().map((m) => m.kind).toList(), ['overheat', 'trim', 'voltage']);
  });

  Widget wrapApp(ObdState state, Widget child) {
    return ChangeNotifierProvider<ObdState>.value(
      value: state,
      child: Consumer<ObdState>(
        builder: (_, s, __) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale(s.isArabic ? 'ar' : 'en'),
          home: child,
        ),
      ),
    );
  }

  testWidgets('WorkshopShellScreen phone NavigationBar & RTL switch with zero overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = ObdState();
    addTearDown(state.dispose);
    state.setLanguage(arabic: false);

    await tester.pumpWidget(wrapApp(state, const WorkshopShellScreen()));
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.text('Workshop'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Job Cards'), findsOneWidget);

    await tester.tap(find.text('Service'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('DTC Encyclopedia'), findsOneWidget);

    await tester.tap(find.text('Tools'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Workshop & Center Settings'), findsOneWidget);
    expect(find.text('Extra Field Tools'), findsNothing); // hidden when focus mode ON

    // Switch to Arabic RTL and enable extra tools
    state.setLanguage(arabic: true);
    await state.setWorkshopFocusMode(false);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('الأدوات'), findsOneWidget);
    expect(find.text('أدوات ميدانية إضافية'), findsOneWidget);
  });

  testWidgets('WorkshopShellScreen tablet uses NavigationRail', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 768));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = ObdState();
    addTearDown(state.dispose);
    await tester.pumpWidget(wrapApp(state, const WorkshopShellScreen()));
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('DtcCardItem Add to Job Card links fault and CustomerDispatchHub shows real total', (tester) async {
    final state = ObdState();
    addTearDown(state.dispose);
    state.setLanguage(arabic: false);

    final dtc = DtcModel(
      code: 'P0301',
      dtcType: 'Stored',
      category: 'Powertrain',
      severity: 'high',
      titleAr: 'فقد إشعال الأسطوانة 1',
      titleEn: 'Cylinder 1 Misfire',
      descriptionAr: 'تم رصد فقد إشعال',
      descriptionEn: 'Misfire detected',
      symptomsAr: const ['اهتزاز'],
      symptomsEn: const ['Rough idle'],
      causesAr: const ['بوجيه'],
      causesEn: const ['Spark plug'],
      workshopCheckAr: 'فحص الكويل',
      workshopCheckEn: 'Check coil',
    );

    await tester.pumpWidget(wrapApp(state, Scaffold(body: DtcCardItem(dtc: dtc))));
    await tester.tap(find.text('P0301'));
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.text('Add to Job Card'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(state.activeJobCard, isNotNull);
    expect(state.activeJobCard!.complaint, contains('P0301'));

    // Update price & customer on that real JobCard and inspect CustomerDispatchHubScreen
    state.activeJobCard!.customer = 'Hassan';
    state.activeJobCard!.phone = '01099887766';
    state.activeJobCard!.items.add(JobLineItem(description: 'Plug', qty: 1, unitPrice: 420));
    await WorkshopStore.saveJob(state.activeJobCard!);

    await tester.pumpWidget(wrapApp(state, const CustomerDispatchHubScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Hassan'), findsWidgets);
    expect(find.text('420 EGP'), findsOneWidget);
  });
}
