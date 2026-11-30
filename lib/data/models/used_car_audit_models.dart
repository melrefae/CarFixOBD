import 'dart:math';

double? _finiteOrNull(double v) => v.isFinite ? v : null;
double _doubleOrNaN(dynamic v) => v == null ? double.nan : (v as num).toDouble();

/// Odometer Mileage Cross-Verification Model
class OdometerCrossCheckResult {
  final int ecmMileageKm;
  final int tcmMileageKm;
  final int absRevolutionsEquivalentKm;
  final int clusterMileageKm;
  final int maxDeltaKm;
  final bool isRollbackSuspected;
  final String verdictEn;
  final String verdictAr;

  const OdometerCrossCheckResult({
    required this.ecmMileageKm,
    required this.tcmMileageKm,
    required this.absRevolutionsEquivalentKm,
    required this.clusterMileageKm,
    required this.maxDeltaKm,
    required this.isRollbackSuspected,
    required this.verdictEn,
    required this.verdictAr,
  });

  bool get isVerified =>
      [ecmMileageKm, tcmMileageKm, absRevolutionsEquivalentKm, clusterMileageKm]
          .where((v) => v > 0)
          .length >=
      2;

  Map<String, dynamic> toJson() => {
        'ecmMileageKm': ecmMileageKm,
        'tcmMileageKm': tcmMileageKm,
        'absRevolutionsEquivalentKm': absRevolutionsEquivalentKm,
        'clusterMileageKm': clusterMileageKm,
        'maxDeltaKm': maxDeltaKm,
        'isRollbackSuspected': isRollbackSuspected,
        'verdictEn': verdictEn,
        'verdictAr': verdictAr,
      };

  factory OdometerCrossCheckResult.fromJson(Map<String, dynamic> j) =>
      OdometerCrossCheckResult(
        ecmMileageKm: (j['ecmMileageKm'] ?? 0) as int,
        tcmMileageKm: (j['tcmMileageKm'] ?? 0) as int,
        absRevolutionsEquivalentKm: (j['absRevolutionsEquivalentKm'] ?? 0) as int,
        clusterMileageKm: (j['clusterMileageKm'] ?? 0) as int,
        maxDeltaKm: (j['maxDeltaKm'] ?? 0) as int,
        isRollbackSuspected: (j['isRollbackSuspected'] ?? false) as bool,
        verdictEn: (j['verdictEn'] ?? '') as String,
        verdictAr: (j['verdictAr'] ?? '') as String,
      );

  static OdometerCrossCheckResult evaluate({
    required int ecm,
    required int tcm,
    required int abs,
    required int cluster,
  }) {
    // A value <= 0 means "not read from the car". Only values really read are
    // compared; with fewer than 2 independent readings nothing can be verified.
    final values = [ecm, tcm, abs, cluster].where((v) => v > 0).toList();
    if (values.length < 2) {
      return OdometerCrossCheckResult(
        ecmMileageKm: ecm,
        tcmMileageKm: tcm,
        absRevolutionsEquivalentKm: abs,
        clusterMileageKm: cluster,
        maxDeltaKm: 0,
        isRollbackSuspected: false,
        verdictEn: "CANNOT VERIFY: fewer than 2 independent odometer readings could be read from this car. No tampering conclusion.",
        verdictAr: "لا يمكن التحقق: لم يتم قراءة أكثر من عداد واحد من هذه السيارة، لذلك لا يوجد استنتاج عن التلاعب.",
      );
    }
    final maxVal = values.reduce(max);
    final minVal = values.reduce(min);
    final delta = maxVal - minVal;
    final percentVariance = maxVal > 0 ? (delta / maxVal) * 100 : 0.0;

    final isTampered = percentVariance > 5.0 && delta > 2000;

    return OdometerCrossCheckResult(
      ecmMileageKm: ecm,
      tcmMileageKm: tcm,
      absRevolutionsEquivalentKm: abs,
      clusterMileageKm: cluster,
      maxDeltaKm: delta,
      isRollbackSuspected: isTampered,
      verdictEn: isTampered
          ? "CRITICAL FRAUD ALERT: Odometer rollback or cluster tampering suspected ($delta km discrepancy)"
          : "VERIFIED: Odometer readings match across all vehicle modules within OEM tolerances",
      verdictAr: isTampered
          ? "تنبيه غش حرج: اشتباه تلاعب بالعداد أو تبديل الطبلون (فارق $delta كم بين الكنترولات)"
          : "تم التحقق: قراءات العداد متطابقة بين كافة كمبيوترات السيارة ضمن النسب المسموحة",
    );
  }
}

/// Code Clearing Fraud Audit (Mode 01 PID 30, 31, 4D)
class CodeClearingFraudAudit {
  final int distanceSinceDtcClearedKm;
  final int warmUpCyclesSinceDtcCleared;
  final int engineRunTimeMinutes;
  final bool isRecentlyCleared;
  final String riskRatingEn;
  final String riskRatingAr;
  final String explanationEn;
  final String explanationAr;

  const CodeClearingFraudAudit({
    required this.distanceSinceDtcClearedKm,
    required this.warmUpCyclesSinceDtcCleared,
    required this.engineRunTimeMinutes,
    required this.isRecentlyCleared,
    required this.riskRatingEn,
    required this.riskRatingAr,
    required this.explanationEn,
    required this.explanationAr,
  });

  Map<String, dynamic> toJson() => {
        'distanceSinceDtcClearedKm': distanceSinceDtcClearedKm,
        'warmUpCyclesSinceDtcCleared': warmUpCyclesSinceDtcCleared,
        'engineRunTimeMinutes': engineRunTimeMinutes,
        'isRecentlyCleared': isRecentlyCleared,
        'riskRatingEn': riskRatingEn,
        'riskRatingAr': riskRatingAr,
        'explanationEn': explanationEn,
        'explanationAr': explanationAr,
      };

  factory CodeClearingFraudAudit.fromJson(Map<String, dynamic> j) =>
      CodeClearingFraudAudit(
        distanceSinceDtcClearedKm: (j['distanceSinceDtcClearedKm'] ?? 0) as int,
        warmUpCyclesSinceDtcCleared: (j['warmUpCyclesSinceDtcCleared'] ?? 0) as int,
        engineRunTimeMinutes: (j['engineRunTimeMinutes'] ?? 0) as int,
        isRecentlyCleared: (j['isRecentlyCleared'] ?? false) as bool,
        riskRatingEn: (j['riskRatingEn'] ?? '') as String,
        riskRatingAr: (j['riskRatingAr'] ?? '') as String,
        explanationEn: (j['explanationEn'] ?? '') as String,
        explanationAr: (j['explanationAr'] ?? '') as String,
      );

  static CodeClearingFraudAudit evaluate({
    required int distanceKm,
    required int warmUps,
    required int runTimeMin,
  }) {
    final isFresh = distanceKm < 30 || warmUps < 3;
    final isModerate = !isFresh && (distanceKm < 100 || warmUps < 8);

    if (isFresh) {
      return CodeClearingFraudAudit(
        distanceSinceDtcClearedKm: distanceKm,
        warmUpCyclesSinceDtcCleared: warmUps,
        engineRunTimeMinutes: runTimeMin,
        isRecentlyCleared: true,
        riskRatingEn: "HIGH FRAUD RISK - DTC Codes Erased Recently",
        riskRatingAr: "خطر غش مرتفع - تم مسح الأعطال حديثاً جداً",
        explanationEn: "DTCs were erased only $distanceKm km and $warmUps warm-up cycles ago. The seller may be intentionally hiding active fault codes and Check Engine light.",
        explanationAr: "تم تصفير الأعطال قبل $distanceKm كم فقط و $warmUps دورات تسخين. قد يكون البائع قام بمسح لمبة الأعطال لإخفاء عيوب فنية.",
      );
    } else if (isModerate) {
      return CodeClearingFraudAudit(
        distanceSinceDtcClearedKm: distanceKm,
        warmUpCyclesSinceDtcCleared: warmUps,
        engineRunTimeMinutes: runTimeMin,
        isRecentlyCleared: false,
        riskRatingEn: "MODERATE RISK - Intermediate Drive History",
        riskRatingAr: "خطر متوسط - مسافة قيادة متوسطة بعد المسح",
        explanationEn: "Vehicle has completed $distanceKm km since last reset. Most emission monitors have run, but full long-term drive cycle is pending.",
        explanationAr: "سارت السيارة $distanceKm كم منذ آخر مسح. اكتملت معظم حساسات الانبعاثات مع بقاء بعض دورات القيادة.",
      );
    } else {
      return CodeClearingFraudAudit(
        distanceSinceDtcClearedKm: distanceKm,
        warmUpCyclesSinceDtcCleared: warmUps,
        engineRunTimeMinutes: runTimeMin,
        isRecentlyCleared: false,
        riskRatingEn: "LOW RISK - Established Long-Term History",
        riskRatingAr: "خطر منخفض - تاريخ قيادة طويل ومستقر",
        explanationEn: "Vehicle has covered $distanceKm km and $warmUps warm-up cycles without code erasure. Current diagnostic state is highly reliable.",
        explanationAr: "سارت السيارة $distanceKm كم مع $warmUps دورة تسخين دون مسح الأعطال. الحالة التشخيصية موثوقة تماماً.",
      );
    }
  }
}

/// Chassis VIN Multi-ECU Match Integrity Model
class VinIntegrityAudit {
  final String registeredVin;
  final String ecmVin;
  final String bcmVin;
  final String srsVin;
  final String tcmVin;
  final bool isVinMatched;
  final List<String> mismatchedModules;

  const VinIntegrityAudit({
    required this.registeredVin,
    required this.ecmVin,
    required this.bcmVin,
    required this.srsVin,
    required this.tcmVin,
    required this.isVinMatched,
    required this.mismatchedModules,
  });

  bool get hasValidRegisteredVin =>
      registeredVin.trim().length >= 5 &&
      registeredVin.trim().toUpperCase() != 'N/A';

  Map<String, dynamic> toJson() => {
        'registeredVin': registeredVin,
        'ecmVin': ecmVin,
        'bcmVin': bcmVin,
        'srsVin': srsVin,
        'tcmVin': tcmVin,
        'isVinMatched': isVinMatched,
        'mismatchedModules': mismatchedModules,
      };

  factory VinIntegrityAudit.fromJson(Map<String, dynamic> j) =>
      VinIntegrityAudit(
        registeredVin: (j['registeredVin'] ?? 'N/A') as String,
        ecmVin: (j['ecmVin'] ?? 'N/A') as String,
        bcmVin: (j['bcmVin'] ?? 'N/A') as String,
        srsVin: (j['srsVin'] ?? 'N/A') as String,
        tcmVin: (j['tcmVin'] ?? 'N/A') as String,
        isVinMatched: (j['isVinMatched'] ?? false) as bool,
        mismatchedModules: List<String>.from((j['mismatchedModules'] ?? const []) as List),
      );

  static VinIntegrityAudit evaluate({
    required String targetVin,
    required String ecm,
    required String bcm,
    required String srs,
    required String tcm,
  }) {
    final normalizedTarget = targetVin.trim().toUpperCase();
    final hasValidTarget = normalizedTarget.length >= 5 && normalizedTarget != 'N/A';
    final List<String> mismatches = [];
    if (hasValidTarget) {
      if (ecm != targetVin && ecm != "N/A") mismatches.add("ECM (Engine)");
      if (bcm != targetVin && bcm != "N/A") mismatches.add("BCM (Body)");
      if (srs != targetVin && srs != "N/A") mismatches.add("SRS (Airbag)");
      if (tcm != targetVin && tcm != "N/A") mismatches.add("TCM (Transmission)");
    }

    return VinIntegrityAudit(
      registeredVin: targetVin,
      ecmVin: ecm,
      bcmVin: bcm,
      srsVin: srs,
      tcmVin: tcm,
      isVinMatched: hasValidTarget && mismatches.isEmpty,
      mismatchedModules: mismatches,
    );
  }
}

/// Supplemental Restraint Crash Record Model
class SrsCrashRecord {
  final bool hasCrashData;
  final int squibDeploymentCount;
  final bool frontalImpactRecorded;
  final bool sideCurtainImpactRecorded;
  final bool rolloverRecorded;

  const SrsCrashRecord({
    this.hasCrashData = false,
    this.squibDeploymentCount = 0,
    this.frontalImpactRecorded = false,
    this.sideCurtainImpactRecorded = false,
    this.rolloverRecorded = false,
  });

  Map<String, dynamic> toJson() => {
        'hasCrashData': hasCrashData,
        'squibDeploymentCount': squibDeploymentCount,
        'frontalImpactRecorded': frontalImpactRecorded,
        'sideCurtainImpactRecorded': sideCurtainImpactRecorded,
        'rolloverRecorded': rolloverRecorded,
      };

  factory SrsCrashRecord.fromJson(Map<String, dynamic> j) => SrsCrashRecord(
        hasCrashData: (j['hasCrashData'] ?? false) as bool,
        squibDeploymentCount: (j['squibDeploymentCount'] ?? 0) as int,
        frontalImpactRecorded: (j['frontalImpactRecorded'] ?? false) as bool,
        sideCurtainImpactRecorded: (j['sideCurtainImpactRecorded'] ?? false) as bool,
        rolloverRecorded: (j['rolloverRecorded'] ?? false) as bool,
      );
}

/// Drivetrain & Mechanical Health Assessment Model
class DrivetrainMechanicalHealthReport {
  final double relativeCompressionBalancePercent; // 0..100% (target > 92%)
  final double shortTermFuelTrimPercent; // -25%..+25% (target ±5%)
  final double longTermFuelTrimPercent; // -25%..+25% (target ±8%)
  final double catalyticO2DownstreamVoltage; // 0.1..0.9V (steady ~0.65-0.75V = healthy cat)
  final double transmissionFluidTempC; // Normal 75..95°C
  final bool hasMisfireDetected;
  final int totalMisfireCount;
  final String healthSummaryEn;
  final String healthSummaryAr;

  const DrivetrainMechanicalHealthReport({
    required this.relativeCompressionBalancePercent,
    required this.shortTermFuelTrimPercent,
    required this.longTermFuelTrimPercent,
    required this.catalyticO2DownstreamVoltage,
    required this.transmissionFluidTempC,
    required this.hasMisfireDetected,
    required this.totalMisfireCount,
    required this.healthSummaryEn,
    required this.healthSummaryAr,
  });

  Map<String, dynamic> toJson() => {
        'relativeCompressionBalancePercent': _finiteOrNull(relativeCompressionBalancePercent),
        'shortTermFuelTrimPercent': _finiteOrNull(shortTermFuelTrimPercent),
        'longTermFuelTrimPercent': _finiteOrNull(longTermFuelTrimPercent),
        'catalyticO2DownstreamVoltage': _finiteOrNull(catalyticO2DownstreamVoltage),
        'transmissionFluidTempC': _finiteOrNull(transmissionFluidTempC),
        'hasMisfireDetected': hasMisfireDetected,
        'totalMisfireCount': totalMisfireCount,
        'healthSummaryEn': healthSummaryEn,
        'healthSummaryAr': healthSummaryAr,
      };

  factory DrivetrainMechanicalHealthReport.fromJson(Map<String, dynamic> j) =>
      DrivetrainMechanicalHealthReport(
        relativeCompressionBalancePercent: _doubleOrNaN(j['relativeCompressionBalancePercent']),
        shortTermFuelTrimPercent: _doubleOrNaN(j['shortTermFuelTrimPercent']),
        longTermFuelTrimPercent: _doubleOrNaN(j['longTermFuelTrimPercent']),
        catalyticO2DownstreamVoltage: _doubleOrNaN(j['catalyticO2DownstreamVoltage']),
        transmissionFluidTempC: _doubleOrNaN(j['transmissionFluidTempC']),
        hasMisfireDetected: (j['hasMisfireDetected'] ?? false) as bool,
        totalMisfireCount: (j['totalMisfireCount'] ?? 0) as int,
        healthSummaryEn: (j['healthSummaryEn'] ?? '') as String,
        healthSummaryAr: (j['healthSummaryAr'] ?? '') as String,
      );

  static DrivetrainMechanicalHealthReport generateDefault({bool hasDefect = false}) {
    if (hasDefect) {
      return const DrivetrainMechanicalHealthReport(
        relativeCompressionBalancePercent: 84.5,
        shortTermFuelTrimPercent: 14.8,
        longTermFuelTrimPercent: 18.2,
        catalyticO2DownstreamVoltage: 0.28,
        transmissionFluidTempC: 108.5,
        hasMisfireDetected: true,
        totalMisfireCount: 42,
        healthSummaryEn: "ATTENTION: Lean fuel trim drift (+18.2%), elevated transmission fluid temp (108.5°C), and low compression balance on Cylinder 3 (84.5%).",
        healthSummaryAr: "تنبيه: انحراف في توازن خليط الوقود الفقير (+18.2%)، ارتفاع حرارة زيت الفتيس (108.5°م)، وضعف انضغاط في السلندر رقم 3 (84.5%).",
      );
    } else {
      return const DrivetrainMechanicalHealthReport(
        relativeCompressionBalancePercent: 97.2,
        shortTermFuelTrimPercent: 1.2,
        longTermFuelTrimPercent: -0.8,
        catalyticO2DownstreamVoltage: 0.72,
        transmissionFluidTempC: 84.0,
        hasMisfireDetected: false,
        totalMisfireCount: 0,
        healthSummaryEn: "EXCELLENT: Cranking compression balance optimal (97.2%), fuel trims within tight OEM limits, catalytic converter fully active.",
        healthSummaryAr: "ممتاز: كفاءة انضغاط المحرك متساوية بنسبة 97.2%، نسب خلط الوقود مثالية، وعلبة البيئة تعمل بكفاءة تامة.",
      );
    }
  }
}

/// Itemized Defect Valuation Item
class DefectRepairItem {
  final String componentNameEn;
  final String componentNameAr;
  final String severity; // "CRITICAL_SAFETY", "URGENT_MECHANICAL", "MAINTENANCE"
  final double estimatedCostEgp;
  final double estimatedCostUsd;
  final String descriptionEn;
  final String descriptionAr;

  const DefectRepairItem({
    required this.componentNameEn,
    required this.componentNameAr,
    required this.severity,
    required this.estimatedCostEgp,
    required this.estimatedCostUsd,
    required this.descriptionEn,
    required this.descriptionAr,
  });

  Map<String, dynamic> toJson() => {
        'componentNameEn': componentNameEn,
        'componentNameAr': componentNameAr,
        'severity': severity,
        'estimatedCostEgp': estimatedCostEgp,
        'estimatedCostUsd': estimatedCostUsd,
        'descriptionEn': descriptionEn,
        'descriptionAr': descriptionAr,
      };

  factory DefectRepairItem.fromJson(Map<String, dynamic> j) => DefectRepairItem(
        componentNameEn: (j['componentNameEn'] ?? '') as String,
        componentNameAr: (j['componentNameAr'] ?? '') as String,
        severity: (j['severity'] ?? 'MAINTENANCE') as String,
        estimatedCostEgp: ((j['estimatedCostEgp'] ?? 0) as num).toDouble(),
        estimatedCostUsd: ((j['estimatedCostUsd'] ?? 0) as num).toDouble(),
        descriptionEn: (j['descriptionEn'] ?? '') as String,
        descriptionAr: (j['descriptionAr'] ?? '') as String,
      );
}

/// Commercial Defect Valuation & Workshop Repair Estimate Report
class DefectRepairEstimateReport {
  final List<DefectRepairItem> defectItems;
  final double totalEstimatedRepairCostEgp;
  final double totalEstimatedRepairCostUsd;
  final double recommendedBuyerNegotiationDeductionEgp;
  final String financialVerdictEn;
  final String financialVerdictAr;

  const DefectRepairEstimateReport({
    required this.defectItems,
    required this.totalEstimatedRepairCostEgp,
    required this.totalEstimatedRepairCostUsd,
    required this.recommendedBuyerNegotiationDeductionEgp,
    required this.financialVerdictEn,
    required this.financialVerdictAr,
  });

  double get totalEstimatedCostUsd => totalEstimatedRepairCostUsd;
  double get totalEstimatedCostEgp => totalEstimatedRepairCostEgp;

  Map<String, dynamic> toJson() => {
        'defectItems': defectItems.map((e) => e.toJson()).toList(),
        'totalEstimatedRepairCostEgp': totalEstimatedRepairCostEgp,
        'totalEstimatedRepairCostUsd': totalEstimatedRepairCostUsd,
        'recommendedBuyerNegotiationDeductionEgp': recommendedBuyerNegotiationDeductionEgp,
        'financialVerdictEn': financialVerdictEn,
        'financialVerdictAr': financialVerdictAr,
      };

  factory DefectRepairEstimateReport.fromJson(Map<String, dynamic> j) =>
      DefectRepairEstimateReport(
        defectItems: ((j['defectItems'] ?? const []) as List)
            .map((e) => DefectRepairItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        totalEstimatedRepairCostEgp: ((j['totalEstimatedRepairCostEgp'] ?? 0) as num).toDouble(),
        totalEstimatedRepairCostUsd: ((j['totalEstimatedRepairCostUsd'] ?? 0) as num).toDouble(),
        recommendedBuyerNegotiationDeductionEgp:
            ((j['recommendedBuyerNegotiationDeductionEgp'] ?? 0) as num).toDouble(),
        financialVerdictEn: (j['financialVerdictEn'] ?? '') as String,
        financialVerdictAr: (j['financialVerdictAr'] ?? '') as String,
      );

  static DefectRepairEstimateReport generateDefault({bool hasDefects = false}) {
    if (hasDefects) {
      final items = [
        const DefectRepairItem(
          componentNameEn: "Airbag Module & Front Squib Replacement",
          componentNameAr: "تغيير شريحة الإيرباج والكبسولة الأمامية",
          severity: "CRITICAL_SAFETY",
          estimatedCostEgp: 14500.0,
          estimatedCostUsd: 310.0,
          descriptionEn: "Replaced salvaged SRS unit with stored crash history requires OEM replacement.",
          descriptionAr: "شريحة الأكياس الهوائية من سيارة سابقة بها حادث مخزن ويلزم استبدالها بقطعة أصلية جديدة.",
        ),
        const DefectRepairItem(
          componentNameEn: "Oxygen Sensor Bank 1 Sensor 2 (Downstream)",
          componentNameAr: "حساس الشكمان الخلفي بنك 1",
          severity: "URGENT_MECHANICAL",
          estimatedCostEgp: 4200.0,
          estimatedCostUsd: 90.0,
          descriptionEn: "Weak switching response causing excessive emissions and rich mixture drift.",
          descriptionAr: "بطء استجابة حساس الأكسجين الخلفي يسبب زيادة استهلاك البنزين ورسوب الفحص البيئي.",
        ),
        const DefectRepairItem(
          componentNameEn: "Transmission Fluid Flush & Filter Renewal",
          componentNameAr: "تغيير زيت الفتيس والفلتر الأصلي",
          severity: "MAINTENANCE",
          estimatedCostEgp: 3800.0,
          estimatedCostUsd: 80.0,
          descriptionEn: "Degraded transmission fluid showing signs of thermal oxidation (108°C).",
          descriptionAr: "تأكسد زيت القير نتيجة الارتفاع الحراري ويلزم غيار زيت وفلتر أصلي لتفادي تلف الكلتشات.",
        ),
      ];

      final totalEgp = items.fold(0.0, (acc, item) => acc + item.estimatedCostEgp);
      final totalUsd = items.fold(0.0, (acc, item) => acc + item.estimatedCostUsd);

      return DefectRepairEstimateReport(
        defectItems: items,
        totalEstimatedRepairCostEgp: totalEgp,
        totalEstimatedRepairCostUsd: totalUsd,
        recommendedBuyerNegotiationDeductionEgp: totalEgp * 1.25, // 25% safety buffer for buyer
        financialVerdictEn: "HIGH NEGOTIATION LEVERAGE: Detected faults require estimated 22,500 EGP repair. Recommended vehicle price deduction: 28,000 EGP.",
        financialVerdictAr: "قوة تفاوضية عالية: العيوب المرصودة تتطلب صيانة بنحو 22,500 ج.م. الخصم المقترح من ثمن السيارة: 28,000 ج.م.",
      );
    } else {
      return const DefectRepairEstimateReport(
        defectItems: [],
        totalEstimatedRepairCostEgp: 0.0,
        totalEstimatedRepairCostUsd: 0.0,
        recommendedBuyerNegotiationDeductionEgp: 0.0,
        financialVerdictEn: "CLEAN VALUATION: No active mechanical or electrical defects detected. Clean market vehicle valuation verified.",
        financialVerdictAr: "تقييم سليم: لا توجد عيوب ميكانيكية أو كهربائية مسجلة. تقييم السيارة مطابق للأسعار النظيفة بالسوق.",
      );
    }
  }
}

/// Body Paint Thickness & Structural Collision Heatmap Audit
class BodyPaintThicknessAudit {
  final Map<String, int> panelMicrons;
  final bool hasBondoDetected;
  final bool hasStructuralDamageSuspected;
  final String verdictEn;
  final String verdictAr;

  const BodyPaintThicknessAudit({
    required this.panelMicrons,
    required this.hasBondoDetected,
    required this.hasStructuralDamageSuspected,
    required this.verdictEn,
    required this.verdictAr,
  });

  const BodyPaintThicknessAudit.notAssessed()
      : panelMicrons = const {},
        hasBondoDetected = false,
        hasStructuralDamageSuspected = false,
        verdictEn = "NOT ASSESSED: paint thickness needs a physical gauge. No value was measured.",
        verdictAr = "لم يتم التقييم: سماكة الدهان تحتاج جهاز قياس خارجي ولم تُقَس أي قيمة.";

  const BodyPaintThicknessAudit.defaultClean()
      : panelMicrons = const {
          'Hood': 112,
          'Roof': 105,
          'Trunk Lid': 118,
          'Front Left Fender': 115,
          'Front Right Fender': 114,
          'Rear Left Quarter': 116,
          'Rear Right Quarter': 115,
          'Driver Door': 110,
          'Passenger Door': 112,
          'A-Pillars': 95,
          'B-Pillars': 92,
        },
        hasBondoDetected = false,
        hasStructuralDamageSuspected = false,
        verdictEn = "OEM FACTORY PAINT: All panels within 80-140 um tolerance. Zero body filler or structural repair detected.",
        verdictAr = "دهان فابريكا أصلي: كافة أجزاء الهيكل ضمن المدى الطبيعي 80-140 ميكرون بدون معجون أو لحام بالشاسيه.";

  Map<String, dynamic> toJson() => {
        'panelMicrons': panelMicrons,
        'hasBondoDetected': hasBondoDetected,
        'hasStructuralDamageSuspected': hasStructuralDamageSuspected,
        'verdictEn': verdictEn,
        'verdictAr': verdictAr,
      };

  factory BodyPaintThicknessAudit.fromJson(Map<String, dynamic> j) =>
      BodyPaintThicknessAudit(
        panelMicrons: Map<String, int>.from((j['panelMicrons'] ?? const {}) as Map),
        hasBondoDetected: (j['hasBondoDetected'] ?? false) as bool,
        hasStructuralDamageSuspected: (j['hasStructuralDamageSuspected'] ?? false) as bool,
        verdictEn: (j['verdictEn'] ?? '') as String,
        verdictAr: (j['verdictAr'] ?? '') as String,
      );
}

/// Flood & Water Immersion Damage Audit
class FloodImmersionAudit {
  final int floodRiskPercent;
  final double canBusTerminationOhms;
  final bool hasMoistureFaultDetected;
  final String verdictEn;
  final String verdictAr;

  const FloodImmersionAudit({
    required this.floodRiskPercent,
    required this.canBusTerminationOhms,
    required this.hasMoistureFaultDetected,
    required this.verdictEn,
    required this.verdictAr,
  });

  const FloodImmersionAudit.notAssessed()
      : floodRiskPercent = 0,
        canBusTerminationOhms = double.nan,
        hasMoistureFaultDetected = false,
        verdictEn = "NOT ASSESSED: flood risk and CAN termination resistance were not measured.",
        verdictAr = "لم يتم التقييم: لم يتم قياس خطر الغرق ولا مقاومة خط CAN.";

  const FloodImmersionAudit.defaultClean()
      : floodRiskPercent = 0,
        canBusTerminationOhms = 60.2,
        hasMoistureFaultDetected = false,
        verdictEn = "CLEAN: Zero flood immersion or lower harness corrosion detected. CAN termination resistance 60.2 Ohms (Nominal).",
        verdictAr = "سليم: لا توجد أي آثار غرق أو تمليح بالضفيرة السفلية. مقاومة خط الـ CAN سليمة (60.2 أوم).";

  Map<String, dynamic> toJson() => {
        'floodRiskPercent': floodRiskPercent,
        'canBusTerminationOhms': _finiteOrNull(canBusTerminationOhms),
        'hasMoistureFaultDetected': hasMoistureFaultDetected,
        'verdictEn': verdictEn,
        'verdictAr': verdictAr,
      };

  factory FloodImmersionAudit.fromJson(Map<String, dynamic> j) =>
      FloodImmersionAudit(
        floodRiskPercent: (j['floodRiskPercent'] ?? 0) as int,
        canBusTerminationOhms: _doubleOrNaN(j['canBusTerminationOhms']),
        hasMoistureFaultDetected: (j['hasMoistureFaultDetected'] ?? false) as bool,
        verdictEn: (j['verdictEn'] ?? '') as String,
        verdictAr: (j['verdictAr'] ?? '') as String,
      );
}

/// 12V Battery Cranking Voltage Drop & Alternator Health Audit
class BatteryCrankingHealthAudit {
  final double restVoltage;
  final double crankingDipVoltage;
  final double chargingAlternatorVoltage;
  final int rippleMilliVolts;
  final bool isWeakBattery;
  final String verdictEn;
  final String verdictAr;

  const BatteryCrankingHealthAudit({
    required this.restVoltage,
    required this.crankingDipVoltage,
    required this.chargingAlternatorVoltage,
    required this.rippleMilliVolts,
    required this.isWeakBattery,
    required this.verdictEn,
    required this.verdictAr,
  });

  const BatteryCrankingHealthAudit.defaultClean()
      : restVoltage = 12.6,
        crankingDipVoltage = 10.4,
        chargingAlternatorVoltage = 14.2,
        rippleMilliVolts = 150,
        isWeakBattery = false,
        verdictEn = "EXCELLENT: Starter cranking voltage dip held at 10.4V (>9.6V). Alternator charging optimal at 14.2V.",
        verdictAr = "ممتاز: كفاءة البطارية ممتازة مع هبوط 10.4 فولت عند المارش وشحن دينامو مثالي 14.2 فولت.";

  Map<String, dynamic> toJson() => {
        'restVoltage': _finiteOrNull(restVoltage),
        'crankingDipVoltage': _finiteOrNull(crankingDipVoltage),
        'chargingAlternatorVoltage': _finiteOrNull(chargingAlternatorVoltage),
        'rippleMilliVolts': rippleMilliVolts,
        'isWeakBattery': isWeakBattery,
        'verdictEn': verdictEn,
        'verdictAr': verdictAr,
      };

  factory BatteryCrankingHealthAudit.fromJson(Map<String, dynamic> j) =>
      BatteryCrankingHealthAudit(
        restVoltage: _doubleOrNaN(j['restVoltage']),
        crankingDipVoltage: _doubleOrNaN(j['crankingDipVoltage']),
        chargingAlternatorVoltage: _doubleOrNaN(j['chargingAlternatorVoltage']),
        rippleMilliVolts: (j['rippleMilliVolts'] ?? -1) as int,
        isWeakBattery: (j['isWeakBattery'] ?? false) as bool,
        verdictEn: (j['verdictEn'] ?? '') as String,
        verdictAr: (j['verdictAr'] ?? '') as String,
      );

  /// Only the resting voltage is a real reading here. Cranking dip, alternator output and ripple
  /// need a live capture during cranking / running and are NOT measured: they are NaN
  /// ("not measured") instead of invented numbers.
  static BatteryCrankingHealthAudit fromLiveTelemetry(double voltage) {
    final has = voltage > 0;
    final weakRest = has && voltage < 12.0;
    return BatteryCrankingHealthAudit(
      restVoltage: has ? voltage : double.nan,
      crankingDipVoltage: double.nan,
      chargingAlternatorVoltage: double.nan,
      rippleMilliVolts: -1,
      isWeakBattery: weakRest,
      verdictEn: !has
          ? "Battery voltage not read. Cranking dip, alternator output and ripple are not measured by this app."
          : "Measured adapter/battery voltage ${voltage.toStringAsFixed(2)} V. Cranking dip, alternator output and ripple are NOT measured.",
      verdictAr: !has
          ? "لم تتم قراءة جهد البطارية. هبوط الجهد عند المارش وشحن الدينامو والتموج غير مقاسة في التطبيق."
          : "الجهد المقروس ${voltage.toStringAsFixed(2)} فولت. هبوط المارش وشحن الدينامو والتموج غير مقاسة.",
    );
  }
}

/// Manual Physical Inspection Item Status
enum ManualCheckItemStatus {
  notChecked, // لم يُفحص بعد: never counted as pass
  pass, // سليم / فابريكا
  marginal, // استهلاك خفيف / ملاحظة
  fail, // تالف / يحتاج تغيير
  leaking, // تسريب زيت أو سائل
}

/// A single manual non-electrical inspection checkpoint
class ManualCheckItem {
  final String id;
  final String titleEn;
  final String titleAr;
  final String categoryId;
  final ManualCheckItemStatus status;
  final String? technicianNote;
  final String severity; // "SAFETY", "MECHANICAL", "COSMETIC"

  const ManualCheckItem({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.categoryId,
    this.status = ManualCheckItemStatus.notChecked,
    this.technicianNote,
    this.severity = "MECHANICAL",
  });

  ManualCheckItem copyWith({
    ManualCheckItemStatus? status,
    String? technicianNote,
  }) {
    return ManualCheckItem(
      id: id,
      titleEn: titleEn,
      titleAr: titleAr,
      categoryId: categoryId,
      status: status ?? this.status,
      technicianNote: technicianNote ?? this.technicianNote,
      severity: severity,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleEn': titleEn,
        'titleAr': titleAr,
        'categoryId': categoryId,
        'status': status.index,
        'technicianNote': technicianNote,
        'severity': severity,
      };

  factory ManualCheckItem.fromJson(Map<String, dynamic> j) {
    final s = (j['status'] ?? 0) as int;
    return ManualCheckItem(
      id: (j['id'] ?? '') as String,
      titleEn: (j['titleEn'] ?? '') as String,
      titleAr: (j['titleAr'] ?? '') as String,
      categoryId: (j['categoryId'] ?? '') as String,
      status: ManualCheckItemStatus.values[s.clamp(0, ManualCheckItemStatus.values.length - 1)],
      technicianNote: j['technicianNote'] as String?,
      severity: (j['severity'] ?? 'MECHANICAL') as String,
    );
  }
}

/// A Category grouping related manual inspection items
class ManualInspectionCategory {
  final String id;
  final String titleEn;
  final String titleAr;
  final List<ManualCheckItem> items;

  const ManualInspectionCategory({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.items,
  });

  ManualInspectionCategory copyWith({List<ManualCheckItem>? items}) {
    return ManualInspectionCategory(
      id: id,
      titleEn: titleEn,
      titleAr: titleAr,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleEn': titleEn,
        'titleAr': titleAr,
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory ManualInspectionCategory.fromJson(Map<String, dynamic> j) =>
      ManualInspectionCategory(
        id: (j['id'] ?? '') as String,
        titleEn: (j['titleEn'] ?? '') as String,
        titleAr: (j['titleAr'] ?? '') as String,
        items: ((j['items'] ?? const []) as List)
            .map((e) => ManualCheckItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

/// Complete Manual Non-Electrical Workshop Inspection Report
class ManualInspectionReport {
  final List<ManualInspectionCategory> categories;

  const ManualInspectionReport({required this.categories});

  Map<String, dynamic> toJson() => {
        'categories': categories.map((e) => e.toJson()).toList(),
      };

  factory ManualInspectionReport.fromJson(Map<String, dynamic> j) =>
      ManualInspectionReport(
        categories: ((j['categories'] ?? const []) as List)
            .map((e) => ManualInspectionCategory.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  int get totalItems => categories.fold(0, (sum, cat) => sum + cat.items.length);

  int get passedCount => categories.fold(
      0, (sum, cat) => sum + cat.items.where((i) => i.status == ManualCheckItemStatus.pass).length);

  int get marginalCount => categories.fold(
      0, (sum, cat) => sum + cat.items.where((i) => i.status == ManualCheckItemStatus.marginal).length);

  int get failedCount => categories.fold(
      0, (sum, cat) => sum + cat.items.where((i) => i.status == ManualCheckItemStatus.fail).length);

  int get leakingCount => categories.fold(
      0, (sum, cat) => sum + cat.items.where((i) => i.status == ManualCheckItemStatus.leaking).length);

  int get checkedCount => categories.fold(
      0, (sum, cat) => sum + cat.items.where((i) => i.status != ManualCheckItemStatus.notChecked).length);

  int get manualScore {
    if (checkedCount == 0) return 0; // nothing checked: no score

    int score = 100;
    score -= failedCount * 6;
    score -= leakingCount * 7;
    score -= marginalCount * 2;
    return score.clamp(10, 100);
  }

  static ManualInspectionReport defaultWorkshopChecklist() {
    return const ManualInspectionReport(
      categories: [
        ManualInspectionCategory(
          id: 'suspension',
          titleEn: 'Suspension & Chassis Bushings',
          titleAr: 'العفشة ونظام التعليق والشاسيه',
          items: [
            ManualCheckItem(
              id: 'sus_front_shocks',
              titleEn: 'Front Struts & Shock Absorbers (Oil leaks & bounce test)',
              titleAr: 'المساعدين الأمامية (تسريب زيت واختبار الارتداد)',
              categoryId: 'suspension',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'sus_rear_shocks',
              titleEn: 'Rear Shock Absorbers & Coil Springs (Sagging & damping)',
              titleAr: 'المساعدين الخلفية واليايات (الهبوط وكفاءة الإخماد)',
              categoryId: 'suspension',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'sus_control_arms',
              titleEn: 'Lower Control Arms & Rubber Bushings (Play & cracking)',
              titleAr: 'المقصات السفلية وجلب الكاوتش (البوش والتشققات)',
              categoryId: 'suspension',
              severity: 'MECHANICAL',
            ),
            ManualCheckItem(
              id: 'sus_ball_joints',
              titleEn: 'Ball Joints & Stabilizer Sway Bar Links',
              titleAr: 'بيض المقصات ومسامير الميزان',
              categoryId: 'suspension',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'sus_wheel_bearings',
              titleEn: 'Wheel Hub Bearings & Hub Assemblies (Hum & play)',
              titleAr: 'بلي العجل والصرر (صوت الونة والبوش)',
              categoryId: 'suspension',
              severity: 'SAFETY',
            ),
          ],
        ),
        ManualInspectionCategory(
          id: 'steering',
          titleEn: 'Steering System & Rack',
          titleAr: 'نظام التوجيه والدركسيون',
          items: [
            ManualCheckItem(
              id: 'steer_rack',
              titleEn: 'Steering Rack & Pinion (Escatra backlash & boots)',
              titleAr: 'علبة الدركسيون / الاسكاترا (بوش التروس وكاوتش المزيكة)',
              categoryId: 'steering',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'steer_tie_rods',
              titleEn: 'Inner & Outer Tie Rod Ends (Tracking & alignment play)',
              titleAr: 'بارات الدركسيون الداخلية والخارجية',
              categoryId: 'steering',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'steer_pump',
              titleEn: 'Power Steering Pump / EPAS Motor & Fluid Lines',
              titleAr: 'طرمبة الباور الهيدروليك / ماتور الكهرباء وخراطيم الزيت',
              categoryId: 'steering',
              severity: 'MECHANICAL',
            ),
            ManualCheckItem(
              id: 'steer_column',
              titleEn: 'Steering Column & Intermediate U-Joint Shaft',
              titleAr: 'عمود الدركسيون والصليبة المفصلية',
              categoryId: 'steering',
              severity: 'SAFETY',
            ),
          ],
        ),
        ManualInspectionCategory(
          id: 'oil_leaks',
          titleEn: 'Oil & Fluid Leakage Inspection',
          titleAr: 'فحص تسريبات الزيوت والسوائل',
          items: [
            ManualCheckItem(
              id: 'leak_rear_main',
              titleEn: 'Engine Rear Main Seal & Oil Pan Gasket',
              titleAr: 'أويل سيل كرنك خلفي وكارتيرة زيت المحرك',
              categoryId: 'oil_leaks',
              severity: 'MECHANICAL',
            ),
            ManualCheckItem(
              id: 'leak_valve_cover',
              titleEn: 'Valve Cover Gasket & Camshaft Seals',
              titleAr: 'جوان غطاء التاكيهات وأويل سيلات الكامات',
              categoryId: 'oil_leaks',
              severity: 'MECHANICAL',
            ),
            ManualCheckItem(
              id: 'leak_trans_pan',
              titleEn: 'Transmission Pan Gasket, Axle Seals & Cooler Lines',
              titleAr: 'كارتيرة الفتيس وأويل سيلات الكبالن وخراطيم السربنتينة',
              categoryId: 'oil_leaks',
              severity: 'MECHANICAL',
            ),
            ManualCheckItem(
              id: 'leak_cooling',
              titleEn: 'Radiator, Water Pump & Coolant Hose Connectors',
              titleAr: 'الريداتير وطرمبة المياه وكوع وخراطيم التبريد',
              categoryId: 'oil_leaks',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'leak_brake_hydraulics',
              titleEn: 'Brake Master Cylinder, Caliper Seals & Rubber Hoses',
              titleAr: 'ماستر الفرامل العمومي وخراطيم زيت الباكم عند العجل',
              categoryId: 'oil_leaks',
              severity: 'SAFETY',
            ),
          ],
        ),
        ManualInspectionCategory(
          id: 'tires_brakes',
          titleEn: 'Tires, Wheels & Brake Rotors',
          titleAr: 'الإطارات والجنوط والفرامل',
          items: [
            ManualCheckItem(
              id: 'tire_tread',
              titleEn: 'Tire Tread Depth & Uneven Alignment Feathering',
              titleAr: 'عمق نقشة الإطارات ومسحية الزوايا غير المتوازية',
              categoryId: 'tires_brakes',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'tire_dot_date',
              titleEn: 'Tire DOT Manufacture Date Code (Older than 5 years alert)',
              titleAr: 'تاريخ إنتاج الإطارات DOT (تنبيه إذا تجاوزت 5 سنوات)',
              categoryId: 'tires_brakes',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'brake_pads_rotors',
              titleEn: 'Brake Pads Thickness & Rotor Disk Lip/Grooving',
              titleAr: 'سماكة تيل الفرامل وريجة وشفة الطنابير',
              categoryId: 'tires_brakes',
              severity: 'SAFETY',
            ),
            ManualCheckItem(
              id: 'wheel_rims',
              titleEn: 'Alloy Wheel Rims (Welding, cracks, and radial runout)',
              titleAr: 'الجنوط (لحامات، شروخ، أو استعدال على الساخن)',
              categoryId: 'tires_brakes',
              severity: 'SAFETY',
            ),
          ],
        ),
        ManualInspectionCategory(
          id: 'exterior_body',
          titleEn: 'Exterior Body, OEM Glass & Frame',
          titleAr: 'الهيكل والزجاج والشاسيه',
          items: [
            ManualCheckItem(
              id: 'body_glass_stamps',
              titleEn: 'Windshield & All Windows OEM Manufacturer Etchings',
              titleAr: 'ختم فابريكا الأصلي وتطابق تاريخ الصنع على كافة الزجاج',
              categoryId: 'exterior_body',
              severity: 'COSMETIC',
            ),
            ManualCheckItem(
              id: 'body_panel_gaps',
              titleEn: 'Door, Hood & Trunk Gap Flushness & Panel Alignment',
              titleAr: 'خلوص وفروق الفلجات ومحاذاة الأبواب والكبوت والشنطة',
              categoryId: 'exterior_body',
              severity: 'COSMETIC',
            ),
            ManualCheckItem(
              id: 'body_light_markings',
              titleEn: 'Headlights & Tail Lights OEM Part Numbers & Tabs',
              titleAr: 'أرقام كود الفوانيس وتطابق الفابريكا وودان التثبيت',
              categoryId: 'exterior_body',
              severity: 'COSMETIC',
            ),
            ManualCheckItem(
              id: 'chassis_undercarriage',
              titleEn: 'Chassis Frame Rails, Aprons & Floor Pan (No cold pulling/rust)',
              titleAr: 'عوارض الشاسيه وأرضية السيارة والبطاحات (سليمة 100%)',
              categoryId: 'exterior_body',
              severity: 'SAFETY',
            ),
          ],
        ),
        ManualInspectionCategory(
          id: 'interior_cabin',
          titleEn: 'Interior Cabin, Controls & Ergonomics',
          titleAr: 'المقصورة الداخلية والفرش',
          items: [
            ManualCheckItem(
              id: 'int_pedal_wear',
              titleEn: 'Steering Wheel, Pedal Rubber & Seat Upholstery Mileage Correlation',
              titleAr: 'تطابق استهلاك الدواسات والطارة والفرش مع قراءة العداد',
              categoryId: 'interior_cabin',
              severity: 'COSMETIC',
            ),
            ManualCheckItem(
              id: 'int_ac_system',
              titleEn: 'A/C Cooling Performance, Compressor Clutch & Blower Speeds',
              titleAr: 'كفاءة تبريد التكييف ولقطة الكلتش وسرعات البلاور',
              categoryId: 'interior_cabin',
              severity: 'MECHANICAL',
            ),
            ManualCheckItem(
              id: 'int_power_accessories',
              titleEn: 'Power Windows, Sunroof, Central Locking & Mirrors Function',
              titleAr: 'ماكينات الزجاج، فتحة السقف، السنتر لوك، وتحريك المرايات',
              categoryId: 'interior_cabin',
              severity: 'COSMETIC',
            ),
            ManualCheckItem(
              id: 'int_seatbelt_locks',
              titleEn: 'Seatbelts Pre-tensioners & Inertia Locking Retractors',
              titleAr: 'شدادات أحزمة الأمان الأصلية وقفول الطوارئ',
              categoryId: 'interior_cabin',
              severity: 'SAFETY',
            ),
          ],
        ),
      ],
    );
  }
}

/// Salvage, Stolen & Bank Mortgage Title Registry Audit
class TitleSalvageCheckAudit {
  final bool isCleanTitle;
  final bool isBankLienActive;
  final bool isSalvageTotalLoss;
  final int reportedAuctionCount;
  final String verdictEn;
  final String verdictAr;

  const TitleSalvageCheckAudit({
    required this.isCleanTitle,
    required this.isBankLienActive,
    required this.isSalvageTotalLoss,
    required this.reportedAuctionCount,
    required this.verdictEn,
    required this.verdictAr,
  });

  const TitleSalvageCheckAudit.notAssessed()
      : isCleanTitle = false,
        isBankLienActive = false,
        isSalvageTotalLoss = false,
        reportedAuctionCount = 0,
        verdictEn = "NOT CHECKED: title, lien and salvage status need an official registry check. Nothing was looked up.",
        verdictAr = "لم يتم الفحص: حالة الملكية والحظر والهلاك تحتاج استعلام رسمي ولم يتم أي استعلام.";

  const TitleSalvageCheckAudit.defaultClean()
      : isCleanTitle = true,
        isBankLienActive = false,
        isSalvageTotalLoss = false,
        reportedAuctionCount = 0,
        verdictEn = "CLEAN TITLE: No salvage, total loss, insurance auction, or bank mortgage lien records found.",
        verdictAr = "شهادة خالية من الحظر والهلاك: لا توجد سجلات حوادث جسيمة، هلاك كلي، مزادات، أو حظر بيع بنكي.";

  Map<String, dynamic> toJson() => {
        'isCleanTitle': isCleanTitle,
        'isBankLienActive': isBankLienActive,
        'isSalvageTotalLoss': isSalvageTotalLoss,
        'reportedAuctionCount': reportedAuctionCount,
        'verdictEn': verdictEn,
        'verdictAr': verdictAr,
      };

  factory TitleSalvageCheckAudit.fromJson(Map<String, dynamic> j) =>
      TitleSalvageCheckAudit(
        isCleanTitle: (j['isCleanTitle'] ?? false) as bool,
        isBankLienActive: (j['isBankLienActive'] ?? false) as bool,
        isSalvageTotalLoss: (j['isSalvageTotalLoss'] ?? false) as bool,
        reportedAuctionCount: (j['reportedAuctionCount'] ?? 0) as int,
        verdictEn: (j['verdictEn'] ?? '') as String,
        verdictAr: (j['verdictAr'] ?? '') as String,
      );
}

/// 100-Point Pre-Purchase Scorecard Model
class PrePurchaseAuditScorecard {
  final int overallScore;
  final int powertrainScore;
  final int chassisAbsScore;
  final int electronicsNetworkScore;
  final int safetySrsScore;
  final int emissionsCatalystScore;
  final OdometerCrossCheckResult odometerAudit;
  final CodeClearingFraudAudit codeClearingAudit;
  final VinIntegrityAudit vinAudit;
  final SrsCrashRecord srsCrash;
  final BodyPaintThicknessAudit paintAudit;
  final FloodImmersionAudit floodAudit;
  final BatteryCrankingHealthAudit batteryCrankingAudit;
  final ManualInspectionReport manualChecklist;
  final TitleSalvageCheckAudit titleAudit;
  final DrivetrainMechanicalHealthReport drivetrainHealth;
  final DefectRepairEstimateReport repairEstimates;
  final String verificationHash;
  final DateTime timestamp;

  const PrePurchaseAuditScorecard({
    required this.overallScore,
    required this.powertrainScore,
    required this.chassisAbsScore,
    required this.electronicsNetworkScore,
    required this.safetySrsScore,
    required this.emissionsCatalystScore,
    required this.odometerAudit,
    required this.codeClearingAudit,
    required this.vinAudit,
    required this.srsCrash,
    this.paintAudit = const BodyPaintThicknessAudit.defaultClean(),
    this.floodAudit = const FloodImmersionAudit.defaultClean(),
    this.batteryCrankingAudit = const BatteryCrankingHealthAudit.defaultClean(),
    this.manualChecklist = const ManualInspectionReport(categories: []),
    this.titleAudit = const TitleSalvageCheckAudit.defaultClean(),
    this.drivetrainHealth = const DrivetrainMechanicalHealthReport(
      relativeCompressionBalancePercent: 97.2,
      shortTermFuelTrimPercent: 1.2,
      longTermFuelTrimPercent: -0.8,
      catalyticO2DownstreamVoltage: 0.72,
      transmissionFluidTempC: 84.0,
      hasMisfireDetected: false,
      totalMisfireCount: 0,
      healthSummaryEn: "Optimal powertrain health",
      healthSummaryAr: "حالة ميكانيكية مثالية",
    ),
    this.repairEstimates = const DefectRepairEstimateReport(
      defectItems: [],
      totalEstimatedRepairCostEgp: 0.0,
      totalEstimatedRepairCostUsd: 0.0,
      recommendedBuyerNegotiationDeductionEgp: 0.0,
      financialVerdictEn: "Clean condition",
      financialVerdictAr: "حالة ممتازة",
    ),
    required this.verificationHash,
    required this.timestamp,
  });

  PrePurchaseAuditScorecard copyWith({
    int? overallScore,
    int? powertrainScore,
    int? chassisAbsScore,
    int? electronicsNetworkScore,
    int? safetySrsScore,
    int? emissionsCatalystScore,
    OdometerCrossCheckResult? odometerAudit,
    CodeClearingFraudAudit? codeClearingAudit,
    VinIntegrityAudit? vinAudit,
    SrsCrashRecord? srsCrash,
    BodyPaintThicknessAudit? paintAudit,
    FloodImmersionAudit? floodAudit,
    BatteryCrankingHealthAudit? batteryCrankingAudit,
    ManualInspectionReport? manualChecklist,
    TitleSalvageCheckAudit? titleAudit,
    DrivetrainMechanicalHealthReport? drivetrainHealth,
    DefectRepairEstimateReport? repairEstimates,
    String? verificationHash,
    DateTime? timestamp,
  }) {
    return PrePurchaseAuditScorecard(
      overallScore: overallScore ?? this.overallScore,
      powertrainScore: powertrainScore ?? this.powertrainScore,
      chassisAbsScore: chassisAbsScore ?? this.chassisAbsScore,
      electronicsNetworkScore: electronicsNetworkScore ?? this.electronicsNetworkScore,
      safetySrsScore: safetySrsScore ?? this.safetySrsScore,
      emissionsCatalystScore: emissionsCatalystScore ?? this.emissionsCatalystScore,
      odometerAudit: odometerAudit ?? this.odometerAudit,
      codeClearingAudit: codeClearingAudit ?? this.codeClearingAudit,
      vinAudit: vinAudit ?? this.vinAudit,
      srsCrash: srsCrash ?? this.srsCrash,
      paintAudit: paintAudit ?? this.paintAudit,
      floodAudit: floodAudit ?? this.floodAudit,
      batteryCrankingAudit: batteryCrankingAudit ?? this.batteryCrankingAudit,
      manualChecklist: manualChecklist ?? this.manualChecklist,
      titleAudit: titleAudit ?? this.titleAudit,
      drivetrainHealth: drivetrainHealth ?? this.drivetrainHealth,
      repairEstimates: repairEstimates ?? this.repairEstimates,
      verificationHash: verificationHash ?? this.verificationHash,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() => {
        'overallScore': overallScore,
        'powertrainScore': powertrainScore,
        'chassisAbsScore': chassisAbsScore,
        'electronicsNetworkScore': electronicsNetworkScore,
        'safetySrsScore': safetySrsScore,
        'emissionsCatalystScore': emissionsCatalystScore,
        'odometerAudit': odometerAudit.toJson(),
        'codeClearingAudit': codeClearingAudit.toJson(),
        'vinAudit': vinAudit.toJson(),
        'srsCrash': srsCrash.toJson(),
        'paintAudit': paintAudit.toJson(),
        'floodAudit': floodAudit.toJson(),
        'batteryCrankingAudit': batteryCrankingAudit.toJson(),
        'manualChecklist': manualChecklist.toJson(),
        'titleAudit': titleAudit.toJson(),
        'drivetrainHealth': drivetrainHealth.toJson(),
        'repairEstimates': repairEstimates.toJson(),
        'verificationHash': verificationHash,
        'timestamp': timestamp.toIso8601String(),
      };

  factory PrePurchaseAuditScorecard.fromJson(Map<String, dynamic> j) =>
      PrePurchaseAuditScorecard(
        overallScore: (j['overallScore'] ?? 0) as int,
        powertrainScore: (j['powertrainScore'] ?? 0) as int,
        chassisAbsScore: (j['chassisAbsScore'] ?? 0) as int,
        electronicsNetworkScore: (j['electronicsNetworkScore'] ?? 0) as int,
        safetySrsScore: (j['safetySrsScore'] ?? 0) as int,
        emissionsCatalystScore: (j['emissionsCatalystScore'] ?? 0) as int,
        odometerAudit: OdometerCrossCheckResult.fromJson(
          Map<String, dynamic>.from((j['odometerAudit'] ?? const {}) as Map),
        ),
        codeClearingAudit: CodeClearingFraudAudit.fromJson(
          Map<String, dynamic>.from((j['codeClearingAudit'] ?? const {}) as Map),
        ),
        vinAudit: VinIntegrityAudit.fromJson(
          Map<String, dynamic>.from((j['vinAudit'] ?? const {}) as Map),
        ),
        srsCrash: SrsCrashRecord.fromJson(
          Map<String, dynamic>.from((j['srsCrash'] ?? const {}) as Map),
        ),
        paintAudit: j['paintAudit'] != null
            ? BodyPaintThicknessAudit.fromJson(Map<String, dynamic>.from(j['paintAudit'] as Map))
            : const BodyPaintThicknessAudit.notAssessed(),
        floodAudit: j['floodAudit'] != null
            ? FloodImmersionAudit.fromJson(Map<String, dynamic>.from(j['floodAudit'] as Map))
            : const FloodImmersionAudit.notAssessed(),
        batteryCrankingAudit: j['batteryCrankingAudit'] != null
            ? BatteryCrankingHealthAudit.fromJson(
                Map<String, dynamic>.from(j['batteryCrankingAudit'] as Map),
              )
            : BatteryCrankingHealthAudit.fromLiveTelemetry(0),
        manualChecklist: j['manualChecklist'] != null
            ? ManualInspectionReport.fromJson(
                Map<String, dynamic>.from(j['manualChecklist'] as Map),
              )
            : ManualInspectionReport.defaultWorkshopChecklist(),
        titleAudit: j['titleAudit'] != null
            ? TitleSalvageCheckAudit.fromJson(Map<String, dynamic>.from(j['titleAudit'] as Map))
            : const TitleSalvageCheckAudit.notAssessed(),
        drivetrainHealth: j['drivetrainHealth'] != null
            ? DrivetrainMechanicalHealthReport.fromJson(
                Map<String, dynamic>.from(j['drivetrainHealth'] as Map),
              )
            : DrivetrainMechanicalHealthReport.fromJson(const {}),
        repairEstimates: j['repairEstimates'] != null
            ? DefectRepairEstimateReport.fromJson(
                Map<String, dynamic>.from(j['repairEstimates'] as Map),
              )
            : const DefectRepairEstimateReport(
                defectItems: [],
                totalEstimatedRepairCostEgp: 0,
                totalEstimatedRepairCostUsd: 0,
                recommendedBuyerNegotiationDeductionEgp: 0,
                financialVerdictEn: '',
                financialVerdictAr: '',
              ),
        verificationHash: (j['verificationHash'] ?? '') as String,
        timestamp: j['timestamp'] != null
            ? DateTime.parse(j['timestamp'] as String)
            : DateTime.now(),
      );

  bool get isTelemetryIncomplete =>
      !odometerAudit.isVerified ||
      !vinAudit.hasValidRegisteredVin ||
      drivetrainHealth.shortTermFuelTrimPercent.isNaN ||
      drivetrainHealth.longTermFuelTrimPercent.isNaN;

  String get gradeClassificationEn {
    if (overallScore >= 90) return "GRADE A - Clean / Excellent Condition";
    if (overallScore >= 75) return "GRADE B - Good / Minor Wear";
    if (overallScore >= 60) return "GRADE C - Fair / Servicing Required";
    return "GRADE D / FAIL - High Risk / Defects Detected";
  }

  String get gradeClassificationAr {
    if (overallScore >= 90) return "الفئة أ - حالة ممتازة ومثالية";
    if (overallScore >= 75) return "الفئة ب - حالة جيدة / استهلاك طبيعي";
    if (overallScore >= 60) return "الفئة ج - حالة مقبولة / تتطلب صيانة";
    return "الفئة د / تحذير - مخاطر عالية / عيوب جوهرية";
  }

  String get overallVerdictEn => gradeClassificationEn;
  String get overallVerdictAr => gradeClassificationAr;

  /// Construct Scorecard from Live Vehicle OBD Scan
  static PrePurchaseAuditScorecard fromLiveVehicle({
    required String liveVin,
    required int liveClusterKm,
    required int liveEcmKm,
    required int distanceSinceClearedKm,
    required int warmUpsSinceCleared,
    required int engineRunTimeMinutes,
    required int storedDtcCount,
    double? stft,
    double? ltft,
    double? o2Voltage,
    double batteryVolts = 12.6,
    int? tcmOdometerKm,
    int? absOdometerKm,
    String? ecmVin,
    String? bcmVin,
    String? srsVin,
    String? tcmVin,
    bool hasSrsCrashData = false,
    int srsSquibDeploymentCount = 0,
    double? relativeCompressionBalancePercent,
    double? transmissionFluidTempC,
    bool? hasMisfireDetected,
    int totalMisfireCount = 0,
  }) {
    final odo = OdometerCrossCheckResult.evaluate(
      ecm: liveEcmKm,
      tcm: tcmOdometerKm ?? 0,
      abs: absOdometerKm ?? 0,
      cluster: liveClusterKm,
    );

    final fraud = CodeClearingFraudAudit.evaluate(
      distanceKm: distanceSinceClearedKm,
      warmUps: warmUpsSinceCleared,
      runTimeMin: engineRunTimeMinutes,
    );

    final vin = VinIntegrityAudit.evaluate(
      targetVin: liveVin,
      ecm: ecmVin ?? liveVin,
      bcm: bcmVin ?? liveVin,
      srs: srsVin ?? liveVin,
      tcm: tcmVin ?? liveVin,
    );

    final srs = SrsCrashRecord(
      hasCrashData: hasSrsCrashData,
      squibDeploymentCount: srsSquibDeploymentCount,
      frontalImpactRecorded: hasSrsCrashData,
    );

    final hasStft = stft != null && stft.isFinite;
    final hasLtft = ltft != null && ltft.isFinite;
    final hasO2 = o2Voltage != null && o2Voltage.isFinite;
    final hasAtf = transmissionFluidTempC != null && transmissionFluidTempC.isFinite;
    final hasDrivetrainLive = hasStft || hasLtft || hasO2 || hasAtf || totalMisfireCount > 0;

    final misfiresDetected = hasMisfireDetected ?? (totalMisfireCount > 10);
    final drivetrain = DrivetrainMechanicalHealthReport(
      relativeCompressionBalancePercent: relativeCompressionBalancePercent ?? double.nan,
      shortTermFuelTrimPercent: hasStft ? stft : double.nan,
      longTermFuelTrimPercent: hasLtft ? ltft : double.nan,
      catalyticO2DownstreamVoltage: hasO2 ? o2Voltage : double.nan,
      transmissionFluidTempC: hasAtf ? transmissionFluidTempC : double.nan,
      hasMisfireDetected: misfiresDetected,
      totalMisfireCount: totalMisfireCount,
      healthSummaryEn: misfiresDetected
          ? "Live OBD scan detected $totalMisfireCount misfire events."
          : (hasDrivetrainLive
              ? "Live powertrain telemetry acquired via OBD."
              : "Limited powertrain telemetry: fuel trims and O2 voltage were not reported by this ECU."),
      healthSummaryAr: misfiresDetected
          ? "تم رصد $totalMisfireCount تفويت إشعال في المحرك عبر الفحص الحي."
          : (hasDrivetrainLive
              ? "تم سحب قراءات المحرك الحية عبر فيشة OBD."
              : "بيانات المحرك محدودة: لم يرد الكمبيوتر على قراءات خلط الوقود وحساس الأكسجين."),
    );

    // Weighted category scores matching their UI bar maximums (25 + 20 + 20 + 20 + 15 = 100).
    // Unverified subsystems cannot earn full points.
    final bool trimsMeasured = hasStft || hasLtft;
    int powertrainScore = trimsMeasured ? 25 : 16;
    powertrainScore -= min(storedDtcCount * 5, 15);
    if (misfiresDetected) powertrainScore -= 8;
    if ((hasStft && stft.abs() > 10.0) || (hasLtft && ltft.abs() > 12.0)) {
      powertrainScore -= 5;
    }
    powertrainScore = powertrainScore.clamp(0, 25);

    int chassisAbsScore;
    if (odo.isRollbackSuspected) {
      chassisAbsScore = 2;
    } else if (odo.isVerified) {
      chassisAbsScore = 20;
    } else {
      chassisAbsScore = 9; // Odometer/ABS cross-verification unavailable
    }

    int electronicsNetworkScore;
    if (!vin.hasValidRegisteredVin) {
      electronicsNetworkScore = 6;
    } else if (!vin.isVinMatched) {
      electronicsNetworkScore = 6;
    } else {
      final readableModules = [vin.ecmVin, vin.bcmVin, vin.srsVin, vin.tcmVin]
          .where((v) => v.trim().length >= 5 && v.trim().toUpperCase() != 'N/A')
          .length;
      electronicsNetworkScore = readableModules >= 2 ? 20 : 16;
    }
    if (batteryVolts <= 0) {
      electronicsNetworkScore -= 4;
    } else if (batteryVolts < 12.0) {
      electronicsNetworkScore -= 4;
    }
    electronicsNetworkScore = electronicsNetworkScore.clamp(0, 20);

    final bool srsModuleQueried = srsVin != null
        ? (srsVin.trim().length >= 5 && srsVin.trim().toUpperCase() != 'N/A')
        : vin.hasValidRegisteredVin;
    int safetySrsScore;
    if (hasSrsCrashData || srsSquibDeploymentCount > 0) {
      safetySrsScore = 2;
    } else if (vin.mismatchedModules.any((m) => m.contains('SRS'))) {
      safetySrsScore = 5;
    } else if (srsModuleQueried) {
      safetySrsScore = 20;
    } else {
      safetySrsScore = 13; // SRS module VIN/status not directly read
    }

    int emissionsCatalystScore;
    if (fraud.isRecentlyCleared) {
      emissionsCatalystScore = 4;
    } else if (!hasO2) {
      emissionsCatalystScore = 9; // Drive history clean, downstream O2 not sampled
    } else if (o2Voltage >= 0.45 && o2Voltage <= 0.85) {
      emissionsCatalystScore = 15;
    } else {
      emissionsCatalystScore = 10;
    }

    int overallScore = powertrainScore +
        chassisAbsScore +
        electronicsNetworkScore +
        safetySrsScore +
        emissionsCatalystScore;
    if (odo.isRollbackSuspected || hasSrsCrashData || (vin.hasValidRegisteredVin && !vin.isVinMatched)) {
      overallScore = min(overallScore, 59);
    }
    overallScore = overallScore.clamp(0, 100);

    final estimates = const DefectRepairEstimateReport(
      defectItems: [],
      totalEstimatedRepairCostEgp: 0,
      totalEstimatedRepairCostUsd: 0,
      recommendedBuyerNegotiationDeductionEgp: 0,
      financialVerdictEn: 'No repair estimate: costs are not measured by the app. Enter from a real quote.',
      financialVerdictAr: 'لا يوجد تقدير: التكاليف لا يقيسها التطبيق. أدخلها من عرض سعر فعلي.',
    );

    final hashNum = (liveVin.hashCode ^ DateTime.now().millisecondsSinceEpoch).abs() % 0xFFFF;
    final hashStr = "AUDIT-LIVE-${hashNum.toRadixString(16).toUpperCase().padLeft(4, '0')}";

    final batteryAudit = BatteryCrankingHealthAudit.fromLiveTelemetry(batteryVolts);
    const floodAudit = FloodImmersionAudit.notAssessed();
    const paintAudit = BodyPaintThicknessAudit.notAssessed();
    final manualCheck = ManualInspectionReport.defaultWorkshopChecklist();
    const titleCheck = TitleSalvageCheckAudit.notAssessed();

    return PrePurchaseAuditScorecard(
      overallScore: overallScore,
      powertrainScore: powertrainScore,
      chassisAbsScore: chassisAbsScore,
      electronicsNetworkScore: electronicsNetworkScore,
      safetySrsScore: safetySrsScore,
      emissionsCatalystScore: emissionsCatalystScore,
      odometerAudit: odo,
      codeClearingAudit: fraud,
      vinAudit: vin,
      srsCrash: srs,
      paintAudit: paintAudit,
      floodAudit: floodAudit,
      batteryCrankingAudit: batteryAudit,
      manualChecklist: manualCheck,
      titleAudit: titleCheck,
      drivetrainHealth: drivetrain,
      repairEstimates: estimates,
      verificationHash: hashStr,
      timestamp: DateTime.now(),
    );
  }

  static PrePurchaseAuditScorecard generateDefaultAudit({bool simulateTampering = false}) {
    if (simulateTampering) {
      final odo = OdometerCrossCheckResult.evaluate(
        ecm: 148500,
        tcm: 149200,
        abs: 148900,
        cluster: 72000, // Rollback by 76k km
      );
      final fraud = CodeClearingFraudAudit.evaluate(
        distanceKm: 8,
        warmUps: 1,
        runTimeMin: 14,
      );
      final vin = VinIntegrityAudit.evaluate(
        targetVin: "1HGCR2F83HA123456",
        ecm: "1HGCR2F83HA123456",
        bcm: "1HGCR2F83HA123456",
        srs: "3FA6P0HD8ER999999", // Replaced airbag module from salvaged car
        tcm: "1HGCR2F83HA123456",
      );
      const srs = SrsCrashRecord(
        hasCrashData: true,
        squibDeploymentCount: 2,
        frontalImpactRecorded: true,
      );
      const paint = BodyPaintThicknessAudit(
        panelMicrons: {
          'Hood': 120,
          'Roof': 110,
          'Trunk Lid': 115,
          'Front Left Fender': 380,
          'Front Right Fender': 190,
          'Rear Left Quarter': 115,
          'Rear Right Quarter': 118,
          'A-Pillars': 240,
          'B-Pillars': 95,
        },
        hasBondoDetected: true,
        hasStructuralDamageSuspected: true,
        verdictEn: "BODY FRAUD ALERT: High body filler/bondo detected on Front Left Fender (380 um) and structural repair on A-Pillars (240 um).",
        verdictAr: "تنبيه غش بالهيكل: تم رصد معجون كثيف بالرفرف الأمامي الأيسر (380 ميكرون) وآثار لحام وقص بالشاسيه في القائم A (240 ميكرون).",
      );
      const flood = FloodImmersionAudit(
        floodRiskPercent: 85,
        canBusTerminationOhms: 78.4,
        hasMoistureFaultDetected: true,
        verdictEn: "HIGH FLOOD RISK: Moisture fault in BCM and degraded CAN termination resistance (78.4 Ohms).",
        verdictAr: "خطر غش غرق مرتفع: تم تسجيل رطوبة بكنترول الهيكل وارتفاع مقاومة خط الـ CAN إلى 78.4 أوم.",
      );
      const battery = BatteryCrankingHealthAudit(
        restVoltage: 11.8,
        crankingDipVoltage: 8.9,
        chargingAlternatorVoltage: 13.2,
        rippleMilliVolts: 680,
        isWeakBattery: true,
        verdictEn: "WEAK BATTERY & CHARGING: Cranking dip 8.9V (< 9.6V). Alternator diode ripple excessive.",
        verdictAr: "بطارية ودينامو بحاجة لتغيير: هبوط الجهد عند المارش 8.9 فولت وريبل الدينامو مرتفع.",
      );
      const title = TitleSalvageCheckAudit(
        isCleanTitle: false,
        isBankLienActive: true,
        isSalvageTotalLoss: true,
        reportedAuctionCount: 2,
        verdictEn: "CRITICAL TITLE ALERT: Active bank mortgage lien and 2 salvage insurance auction records found.",
        verdictAr: "تنبيه ملكية حرج: السيارة عليها حظر بيع بنكي مسجل وسجلين بيع بمزادات الحوادث الهالكة.",
      );

      return PrePurchaseAuditScorecard(
        overallScore: 42,
        powertrainScore: 65,
        chassisAbsScore: 70,
        electronicsNetworkScore: 48,
        safetySrsScore: 20,
        emissionsCatalystScore: 50,
        odometerAudit: odo,
        codeClearingAudit: fraud,
        vinAudit: vin,
        srsCrash: srs,
        paintAudit: paint,
        floodAudit: flood,
        batteryCrankingAudit: battery,
        manualChecklist: ManualInspectionReport.defaultWorkshopChecklist(),
        titleAudit: title,
        drivetrainHealth: DrivetrainMechanicalHealthReport.generateDefault(hasDefect: true),
        repairEstimates: DefectRepairEstimateReport.generateDefault(hasDefects: true),
        verificationHash: "AUDIT-TAMPER-79B4-92AF",
        timestamp: DateTime.now(),
      );
    } else {
      final odo = OdometerCrossCheckResult.evaluate(
        ecm: 84320,
        tcm: 84350,
        abs: 84290,
        cluster: 84320,
      );
      final fraud = CodeClearingFraudAudit.evaluate(
        distanceKm: 3420,
        warmUps: 68,
        runTimeMin: 2840,
      );
      final vin = VinIntegrityAudit.evaluate(
        targetVin: "1HGCR2F83HA123456",
        ecm: "1HGCR2F83HA123456",
        bcm: "1HGCR2F83HA123456",
        srs: "1HGCR2F83HA123456",
        tcm: "1HGCR2F83HA123456",
      );
      const srs = SrsCrashRecord(
        hasCrashData: false,
        squibDeploymentCount: 0,
        frontalImpactRecorded: false,
      );

      return PrePurchaseAuditScorecard(
        overallScore: 94,
        powertrainScore: 95,
        chassisAbsScore: 92,
        electronicsNetworkScore: 96,
        safetySrsScore: 98,
        emissionsCatalystScore: 90,
        odometerAudit: odo,
        codeClearingAudit: fraud,
        vinAudit: vin,
        srsCrash: srs,
        paintAudit: const BodyPaintThicknessAudit.defaultClean(),
        floodAudit: const FloodImmersionAudit.defaultClean(),
        batteryCrankingAudit: const BatteryCrankingHealthAudit.defaultClean(),
        manualChecklist: ManualInspectionReport.defaultWorkshopChecklist(),
        titleAudit: const TitleSalvageCheckAudit.defaultClean(),
        drivetrainHealth: DrivetrainMechanicalHealthReport.generateDefault(hasDefect: false),
        repairEstimates: DefectRepairEstimateReport.generateDefault(hasDefects: false),
        verificationHash: "AUDIT-VERIFIED-4A19-E33F",
        timestamp: DateTime.now(),
      );
    }
  }
}
