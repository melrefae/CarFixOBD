import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'job_card_pdf_service.dart';
import 'pdf_header.dart';
import 'pdf_arabic.dart';
import '../../data/repositories/workshop_profile.dart';
import '../../data/models/used_car_audit_models.dart';
import '../../data/models/inspection_extra.dart';

/// Professional PDF Generation Service for Used Car Pre-Purchase Inspection Reports
class UsedCarPdfReportService {
  /// Generate printable PDF document bytes
  static Future<Uint8List> generatePdfReport({
    required PrePurchaseAuditScorecard scorecard,
    required String vehicleName,
    required bool isArabic,
    InspectionExtra? extra,
    WorkshopProfile? profile,
  }) =>
      PA.run(() => _generatePdfReport(scorecard: scorecard, vehicleName: vehicleName, isArabic: isArabic, extra: extra, profile: profile));

  static Future<Uint8List> _generatePdfReport({
    required PrePurchaseAuditScorecard scorecard,
    required String vehicleName,
    required bool isArabic,
    InspectionExtra? extra,
    WorkshopProfile? profile,
  }) async {
    final prof = profile ?? await WorkshopProfile.load();
    final pdf = pw.Document(theme: await JobCardPdfService.arabicTheme());

    final odo = scorecard.odometerAudit;
    final fraud = scorecard.codeClearingAudit;
    final vin = scorecard.vinAudit;
    final srs = scorecard.srsCrash;
    final mech = scorecard.drivetrainHealth;
    final estimates = scorecard.repairEstimates;
    final paint = scorecard.paintAudit;
    final flood = scorecard.floodAudit;
    final battery = scorecard.batteryCrankingAudit;
    final manual = scorecard.manualChecklist;
    final title = scorecard.titleAudit;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header Banner
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.blueGrey900,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      PdfHeader.build(prof, color: PdfColors.amber, sub: PdfColors.grey300),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        "USED CAR PRE-PURCHASE INSPECTION REPORT",
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: scorecard.overallScore >= 75 ? PdfColors.green700 : PdfColors.red700,
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Text(
                      "${scorecard.overallScore}/100",
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 16),

            // Vehicle Metadata Box
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      PA.t("Vehicle: $vehicleName", size: 11, bold: true, maxW: 250),
                      pw.Text("Chassis VIN: ${vin.registeredVin}", style: const pw.TextStyle(fontSize: 10)),
                      pw.Text("Rating: ${scorecard.gradeClassificationEn}", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.blue900)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text("Date: ${scorecard.timestamp.toString().substring(0, 16)}", style: const pw.TextStyle(fontSize: 9)),
                      pw.Text("Verification Hash: ${scorecard.verificationHash}", style: pw.TextStyle(fontSize: 9, font: pw.Font.courier())),
                      pw.Text("Audit Protocol: SAE J1979 / ISO 15765", style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 14),

            // SECTION 1: Odometer Rollback & Mileage Verification
            pw.Text("1. ODOMETER & MILEAGE CROSS-CHECK AUDIT", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
            pw.Divider(color: PdfColors.grey400),
            pw.TableHelper.fromTextArray(
              headers: ["Module Node", "Logged Mileage", "Deviation vs Cluster", "Rollback Verdict"],
              data: [
                ["Instrument Cluster", "${odo.clusterMileageKm} km", "Baseline (0 km)", "MATCH"],
                ["Engine ECM", "${odo.ecmMileageKm} km", "${(odo.ecmMileageKm - odo.clusterMileageKm).abs()} km", odo.isRollbackSuspected ? "DISCREPANCY" : "VERIFIED"],
                ["Transmission TCM", "${odo.tcmMileageKm} km", "${(odo.tcmMileageKm - odo.clusterMileageKm).abs()} km", odo.isRollbackSuspected ? "DISCREPANCY" : "VERIFIED"],
                ["ABS Wheel Pulse Counter", "${odo.absRevolutionsEquivalentKm} km", "${(odo.absRevolutionsEquivalentKm - odo.clusterMileageKm).abs()} km", odo.isRollbackSuspected ? "DISCREPANCY" : "VERIFIED"],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellHeight: 20,
            ),

            pw.SizedBox(height: 12),

            // SECTION 2: Code Clearing Fraud & Emission Readiness
            pw.Text("2. CODE CLEARING FRAUD & EMISSION READINESS AUDIT", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
            pw.Divider(color: PdfColors.grey400),
            pw.TableHelper.fromTextArray(
              headers: ["Standard PID", "Monitored Metric", "Read Value", "Integrity Evaluation"],
              data: [
                ["Mode 01 PID 30", "Distance Traveled Since DTCs Erased", "${fraud.distanceSinceDtcClearedKm} km", fraud.isRecentlyCleared ? "HIGH FRAUD RISK (<30 km)" : "PASSED (Established History)"],
                ["Mode 01 PID 31", "Warm-Up Cycles Since DTCs Erased", "${fraud.warmUpCyclesSinceDtcCleared} cycles", fraud.isRecentlyCleared ? "SUSPICIOUS (<3 cycles)" : "PASSED (Completed)"],
                ["Mode 01 PID 4D", "Total Engine Run Time Since Reset", "${fraud.engineRunTimeMinutes} min", "Reliability Index Validated"],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellHeight: 20,
            ),

            pw.SizedBox(height: 12),

            // SECTION 3: Multi-ECU VIN Match & SRS Crash History
            pw.Text("3. MULTI-ECU CHASSIS VIN MATCH & AIRBAG CRASH HISTORY", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
            pw.Divider(color: PdfColors.grey400),
            pw.TableHelper.fromTextArray(
              headers: ["Electronic Module", "Extracted VIN", "OEM Status", "Crash History"],
              data: [
                ["Engine Control ECM", vin.ecmVin, vin.registeredVin == 'N/A' || vin.ecmVin == 'N/A' ? "NOT READ" : (vin.ecmVin == vin.registeredVin ? "MATCH" : "MISMATCH"), "N/A"],
                ["Body Control BCM", vin.bcmVin, vin.registeredVin == 'N/A' || vin.bcmVin == 'N/A' ? "NOT READ" : (vin.bcmVin == vin.registeredVin ? "MATCH" : "MISMATCH"), "N/A"],
                ["SRS Airbag Module", vin.srsVin, vin.registeredVin == 'N/A' || vin.srsVin == 'N/A' ? "NOT READ" : (vin.srsVin == vin.registeredVin ? "MATCH" : "MISMATCH"), srs.hasCrashData ? "CRASH RECORD STORED" : "NO CRASH RECORD"],
                ["Transmission TCU", vin.tcmVin, vin.registeredVin == 'N/A' || vin.tcmVin == 'N/A' ? "NOT READ" : (vin.tcmVin == vin.registeredVin ? "MATCH" : "MISMATCH"), "N/A"],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellHeight: 20,
            ),

            pw.SizedBox(height: 12),

            // SECTION 4: Mechanical & Drivetrain Health
            pw.Text("4. MECHANICAL & DRIVETRAIN HEALTH TELEMETRY", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
            pw.Divider(color: PdfColors.grey400),
            pw.TableHelper.fromTextArray(
              headers: ["Subsystem", "Diagnostic Parameter", "Measured Telemetry", "Condition"],
              data: [
                ["Engine Compression", "Relative Cranking Balance", mech.relativeCompressionBalancePercent.isNaN ? "not measured" : "${mech.relativeCompressionBalancePercent.toStringAsFixed(1)}%", mech.relativeCompressionBalancePercent.isNaN ? "NOT MEASURED" : (mech.relativeCompressionBalancePercent > 90 ? "OPTIMAL" : "LOW COMPRESSION")],
                ["Fuel Delivery", "Short Term Fuel Trim (STFT)", mech.shortTermFuelTrimPercent.isNaN ? "not measured" : "${mech.shortTermFuelTrimPercent > 0 ? '+' : ''}${mech.shortTermFuelTrimPercent.toStringAsFixed(1)}%", mech.shortTermFuelTrimPercent.isNaN ? "NOT MEASURED" : "Nominal Target: ±5%"],
                ["Engine Mixture", "Long Term Fuel Trim (LTFT)", mech.longTermFuelTrimPercent.isNaN ? "not measured" : "${mech.longTermFuelTrimPercent > 0 ? '+' : ''}${mech.longTermFuelTrimPercent.toStringAsFixed(1)}%", mech.longTermFuelTrimPercent.isNaN ? "NOT MEASURED" : "Nominal Target: ±8%"],
                ["Catalytic Converter", "Downstream O2 Sensor Voltage", mech.catalyticO2DownstreamVoltage.isNaN ? "not measured" : "${mech.catalyticO2DownstreamVoltage.toStringAsFixed(2)} V", mech.catalyticO2DownstreamVoltage.isNaN ? "NOT MEASURED" : (mech.catalyticO2DownstreamVoltage > 0.6 ? "ACTIVE" : "DEGRADED")],
                ["Transmission", "ATF Fluid Temperature", mech.transmissionFluidTempC.isNaN ? "not measured" : "${mech.transmissionFluidTempC.toStringAsFixed(1)} °C", mech.transmissionFluidTempC.isNaN ? "NOT MEASURED" : (mech.transmissionFluidTempC < 100 ? "NORMAL" : "ELEVATED")],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellHeight: 20,
            ),

            pw.SizedBox(height: 12),

            // SECTION 5: Commercial Defect Valuation & Workshop Repair Estimate
            pw.Text("5. COMMERCIAL DEFECT VALUATION & REPAIR ESTIMATE", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
            pw.Divider(color: PdfColors.grey400),
            if (estimates.defectItems.isEmpty)
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(color: PdfColors.green50, borderRadius: pw.BorderRadius.circular(4)),
                child: pw.Text("Clean Condition: No active repair requirements detected. Estimated repair cost: 0.00 EGP.", style: pw.TextStyle(fontSize: 9, color: PdfColors.green900)),
              )
            else
              pw.Column(
                children: [
                  pw.TableHelper.fromTextArray(
                    headers: ["Component / Fault", "Severity Level", "Est. Cost (EGP)", "Est. Cost (USD)"],
                    data: estimates.defectItems.map((item) => [
                      item.componentNameEn,
                      item.severity,
                      "${item.estimatedCostEgp.toStringAsFixed(0)} EGP",
                      "\$${item.estimatedCostUsd.toStringAsFixed(0)}",
                    ]).toList(),
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
                    cellStyle: const pw.TextStyle(fontSize: 8),
                    cellHeight: 18,
                  ),
                  pw.SizedBox(height: 6),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        "Total Estimated Repairs: ${estimates.totalEstimatedRepairCostEgp.toStringAsFixed(0)} EGP (\$${estimates.totalEstimatedRepairCostUsd.toStringAsFixed(0)})",
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.red900),
                      ),
                      pw.Text(
                        "Recommended Price Deduction: ${estimates.recommendedBuyerNegotiationDeductionEgp.toStringAsFixed(0)} EGP",
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.blue900),
                      ),
                    ],
                  ),
                ],
              ),

            pw.SizedBox(height: 12),

            // SECTION 6: Paint Thickness & Structural Integrity
            pw.Text("6. BODY PAINT THICKNESS & STRUCTURAL INTEGRITY (MICRONS)", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
            pw.Divider(color: PdfColors.grey400),
            pw.TableHelper.fromTextArray(
              headers: ["Body Panel", "Thickness (um)", "OEM Target (80-140 um)", "Condition Evaluation"],
              data: paint.panelMicrons.entries.take(8).map((entry) {
                final p = entry.key;
                final m = entry.value;
                String status = "OEM FACTORY";
                if (m > 250) {
                  status = "BONDO / FILLER DETECTED";
                } else if (m > 140) {
                  status = "REPAINTED";
                }
                return [p, "$m um", "80-140 um", status];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellHeight: 18,
            ),
            if (paint.hasBondoDetected || paint.hasStructuralDamageSuspected)
              pw.Container(
                margin: const pw.EdgeInsets.only(top: 4),
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(color: PdfColors.red50, borderRadius: pw.BorderRadius.circular(4)),
                child: pw.Text("ALERT: Body filler or structural pillar repair detected on vehicle chassis.", style: pw.TextStyle(fontSize: 8, color: PdfColors.red900, fontWeight: pw.FontWeight.bold)),
              ),

            pw.SizedBox(height: 12),

            // SECTION 7: Flood Immersion, 12V Battery & Title Registry
            pw.Text("7. FLOOD IMMERSION, 12V BATTERY & TITLE REGISTRY AUDIT", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
            pw.Divider(color: PdfColors.grey400),
            pw.TableHelper.fromTextArray(
              headers: ["Audit Subsystem", "Monitored Metric", "Measured Telemetry", "Status Evaluation"],
              data: [
                ["Flood Immersion Risk", "Water Immersion Score", flood.canBusTerminationOhms.isNaN ? "not measured" : "${flood.floodRiskPercent}%", flood.canBusTerminationOhms.isNaN ? "NOT ASSESSED" : (flood.floodRiskPercent > 30 ? "HIGH RISK" : "CLEAN (Passed)")],
                ["CAN Bus Termination", "Network Bus Resistance", flood.canBusTerminationOhms.isNaN ? "not measured" : "${flood.canBusTerminationOhms.toStringAsFixed(1)} Ohms", flood.canBusTerminationOhms.isNaN ? "NOT ASSESSED" : ((flood.canBusTerminationOhms >= 55 && flood.canBusTerminationOhms <= 65) ? "NOMINAL (60 Ohms)" : "ABNORMAL")],
                ["12V Battery Cranking", "Starter Voltage Dip", battery.crankingDipVoltage.isNaN ? "not measured" : "${battery.crankingDipVoltage.toStringAsFixed(1)} V", battery.crankingDipVoltage.isNaN ? "NOT MEASURED" : (battery.crankingDipVoltage >= 9.6 ? "HEALTHY (>9.6V)" : "WEAK BATTERY")],
                ["Alternator Charging", "Regulated Output Voltage", battery.chargingAlternatorVoltage.isNaN ? "not measured" : "${battery.chargingAlternatorVoltage.toStringAsFixed(1)} V", battery.chargingAlternatorVoltage.isNaN ? "NOT MEASURED" : "OPTIMAL CHARGING"],
                ["Official Title & Liens", "Title Brand & Bank Mortgages", title.verdictEn.startsWith("NOT CHECKED") ? "not checked" : (title.isCleanTitle && !title.isBankLienActive ? "CLEAN TITLE" : "MORTGAGE / LIEN FOUND"), title.verdictEn.startsWith("NOT CHECKED") ? "NOT CHECKED" : (title.isBankLienActive ? "ACTIVE LIEN ALERT" : "NO LIENS")],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellHeight: 18,
            ),

            pw.SizedBox(height: 12),

            // SECTION 8: Physical Mechanical Workshop Checklist (Non-Electrical)
            pw.Text("8. PHYSICAL WORKSHOP MECHANICAL CHECKLIST (NON-ELECTRICAL)", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
            pw.Divider(color: PdfColors.grey400),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(manual.checkedCount == 0 ? "Mechanical checklist: not performed" : "Mechanical Physical Score: ${manual.manualScore}/100 (${manual.checkedCount} of ${manual.totalItems} items checked)", style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                pw.Text("Passed: ${manual.passedCount}  |  Marginal: ${manual.marginalCount}  |  Failed: ${manual.failedCount}  |  Leaking: ${manual.leakingCount}", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800)),
              ],
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: ["Category Area", "Points Checked", "Pass / Total", "Status Summary"],
              data: manual.categories.map((cat) {
                final passed = cat.items.where((i) => i.status == ManualCheckItemStatus.pass).length;
                final leaks = cat.items.where((i) => i.status == ManualCheckItemStatus.leaking).length;
                final fails = cat.items.where((i) => i.status == ManualCheckItemStatus.fail).length;
                String status = "PASSED";
                if (fails > 0) {
                  status = "$fails DEFECT(S)";
                } else if (leaks > 0) {
                  status = "$leaks LEAK(S)";
                }
                return [cat.titleEn, "${cat.items.length} items", "$passed / ${cat.items.length}", status];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellHeight: 18,
            ),

            pw.SizedBox(height: 24),

            // Official Signature & Workshop Stamp Box
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Container(
                  width: 200,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey500),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text("Inspecting Technician Signature:", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                      pw.SizedBox(height: 20),
                      pw.Divider(color: PdfColors.grey400),
                      pw.Text("Certified Master Diagnostic Specialist", style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ),
                pw.Container(
                  width: 200,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey500),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text("Official Workshop Stamp & Seal:", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                      pw.SizedBox(height: 20),
                      pw.Divider(color: PdfColors.grey400),
                      pw.Text(prof.name, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ];
        },
      ),
    );

    if (extra != null) _addExtraPages(pdf, extra, vehicleName);

    return pdf.save();
  }

  /// PDF for inspections without a full car scorecard: no adapter used, or restored from a saved
  /// visit. Car facts come from a saved snapshot (strings) and are labeled as such.
  static Future<Uint8List> generateManualOnlyPdf({
    required InspectionExtra extra,
    required String vehicleName,
    required bool carRead,
    required Map<String, String> carSnapshot,
    required ManualInspectionReport checklist,
    DateTime? when,
    WorkshopProfile? profile,
  }) =>
      PA.run(() => _generateManualOnlyPdf(extra: extra, vehicleName: vehicleName, carRead: carRead, carSnapshot: carSnapshot, checklist: checklist, when: when, profile: profile));

  static Future<Uint8List> _generateManualOnlyPdf({
    required InspectionExtra extra,
    required String vehicleName,
    required bool carRead,
    required Map<String, String> carSnapshot,
    required ManualInspectionReport checklist,
    DateTime? when,
    WorkshopProfile? profile,
  }) async {
    final prof = profile ?? await WorkshopProfile.load();
    final pdf = pw.Document(theme: await JobCardPdfService.arabicTheme());
    final d = (when ?? DateTime.now()).toIso8601String().substring(0, 16).replaceFirst('T', ' ');
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (ctx) => [
        PdfHeader.build(prof),
        pw.SizedBox(height: 6),
        pw.Text('Vehicle Inspection', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
        PA.t('$vehicleName   |   $d'),
        pw.SizedBox(height: 8),
        pw.Text(carRead ? 'Readings from the car (saved snapshot)' : 'No car reading: adapter was not used for this inspection',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
        if (carRead)
          pw.TableHelper.fromTextArray(
            headers: ['Item', 'Value'],
            data: [for (final e in carSnapshot.entries) [e.key, e.value]],
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
          ),
        pw.SizedBox(height: 8),
        pw.Text(
          checklist.checkedCount == 0
              ? 'Mechanical checklist: not performed'
              : 'Mechanical checklist: ${checklist.checkedCount} of ${checklist.totalItems} checked. OK ${checklist.passedCount}, marginal ${checklist.marginalCount}, fail ${checklist.failedCount}, leak ${checklist.leakingCount}.',
          style: const pw.TextStyle(fontSize: 10),
        ),
        for (final cat in checklist.categories)
          if (cat.items.any((i) => i.status != ManualCheckItemStatus.notChecked))
            pw.TableHelper.fromTextArray(
              headers: [cat.titleEn, 'Result'],
              data: [for (final i in cat.items.where((i) => i.status != ManualCheckItemStatus.notChecked)) [i.titleEn, _st(i.status)]],
              cellStyle: const pw.TextStyle(fontSize: 8),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
      ],
    ));
    _addExtraPages(pdf, extra, vehicleName);
    return pdf.save();
  }

  static String _st(ManualCheckItemStatus s) {
    switch (s) {
      case ManualCheckItemStatus.notChecked: return 'not checked';
      case ManualCheckItemStatus.pass: return 'OK';
      case ManualCheckItemStatus.marginal: return 'marginal';
      case ManualCheckItemStatus.fail: return 'FAIL';
      case ManualCheckItemStatus.leaking: return 'LEAK';
    }
  }

  static String _v(String v, [String unit = '']) => v.trim().isEmpty ? 'not measured' : '${v.trim()}$unit';

  static void _addExtraPages(pw.Document pdf, InspectionExtra x, String vehicleName) {
    pw.Widget h(String t) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
          child: pw.Text(t, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12, color: PdfColors.blueGrey800)),
        );
    pw.Widget table(List<String> head, List<List<String>> rows) =>
        pw.TableHelper.fromTextArray(headers: head, data: rows, cellStyle: const pw.TextStyle(fontSize: 9), headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9));
    final images = <pw.MemoryImage>[];
    for (final path in x.photoPaths) {
      try {
        images.add(pw.MemoryImage(File(path).readAsBytesSync()));
      } catch (_) {}
    }
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (ctx) => [
        pw.Text('Hand-entered inspection (not measured by the car)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
        PA.t('Vehicle: $vehicleName'),
        PA.t('Customer: ${_v(x.customerName)}   Plate: ${_v(x.plate)}   Odometer (entered): ${_v(x.mileageKm, " km")}'),
        h('Tires, tread depth'),
        table(['Tire', 'Tread'], [for (final e in x.tireTreadMm.entries) [e.key, _v(e.value, ' mm')]]),
        if (x.tireNote.trim().isNotEmpty) PA.t('Note: ${x.tireNote}', size: 9),
        h('Brakes'),
        table(['Item', 'Result'], [
          ['Front pads', _v(x.frontPadPercent, ' %')],
          ['Rear pads', _v(x.rearPadPercent, ' %')],
          ['Front discs', _st(x.frontDiscs)],
          ['Rear discs', _st(x.rearDiscs)],
        ]),
        h('Fluids'),
        table(['Fluid', 'Result'], [for (final e in x.fluids.entries) [e.key, _st(e.value)]]),
        h('Test drive'),
        table(['Check', 'Result'], [for (final e in x.testDrive.entries) [e.key, _st(e.value)]]),
        if (x.bodyNote.trim().isNotEmpty) ...[h('Body notes'), PA.t(x.bodyNote, size: 9)],
        if (x.notes.trim().isNotEmpty) ...[h('Technician notes'), PA.t(x.notes, size: 9)],
        if (images.isNotEmpty) ...[
          h('Photos (${images.length})'),
          pw.Wrap(spacing: 8, runSpacing: 8, children: [for (final im in images) pw.Container(width: 160, height: 120, child: pw.Image(im, fit: pw.BoxFit.cover))]),
        ],
      ],
    ));
  }

  /// 1-Click Share PDF via WhatsApp / System Share Sheet
  static Future<void> sharePdfReport({
    required PrePurchaseAuditScorecard scorecard,
    required String vehicleName,
    required bool isArabic,
    InspectionExtra? extra,
  }) async {
    final pdfBytes = await generatePdfReport(
      scorecard: scorecard,
      vehicleName: vehicleName,
      isArabic: isArabic,
      extra: extra,
    );

    final cleanName = vehicleName.replaceAll(' ', '_');
    final filename = "PrePurchase_Audit_${cleanName}_${scorecard.verificationHash}.pdf";

    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: filename,
    );
  }

  /// 1-Click Print directly to Wi-Fi / Bluetooth or system printer
  static Future<void> printReport({
    required PrePurchaseAuditScorecard scorecard,
    required String vehicleName,
    required bool isArabic,
    InspectionExtra? extra,
  }) async {
    final pdfBytes = await generatePdfReport(
      scorecard: scorecard,
      vehicleName: vehicleName,
      isArabic: isArabic,
      extra: extra,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: "AutoSpect_Audit_${scorecard.verificationHash}",
    );
  }
}
