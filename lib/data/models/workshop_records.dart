/// Saved inspection visit (one per inspection, grouped per car by plate or VIN).
class InspectionRecord {
  final String id;
  final DateTime createdAt;
  final String plate;
  final String customer;
  final String vehicleName;
  final String vin; // from the car, may be empty
  final bool carRead; // false = "no car" inspection
  final Map<String, String> carSnapshot; // facts read from the car (strings, 'not read' when missing)
  final Map<String, dynamic> extra; // InspectionExtra.toJson()
  final Map<String, int> checklist; // item id -> ManualCheckItemStatus index
  final String? pdfPath;

  const InspectionRecord({
    required this.id,
    required this.createdAt,
    required this.plate,
    required this.customer,
    required this.vehicleName,
    required this.vin,
    required this.carRead,
    required this.carSnapshot,
    required this.extra,
    required this.checklist,
    this.pdfPath,
  });

  /// Cars are matched by VIN if known, else by plate (upper-case, no spaces).
  String get carKey {
    final v = vin.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (v.isNotEmpty && v != 'N/A' && v != 'UNKNOWN') return 'VIN:$v';
    final p = plate.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (p.isNotEmpty) return 'PLATE:$p';
    return 'UNKNOWN';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'plate': plate,
        'customer': customer,
        'vehicleName': vehicleName,
        'vin': vin,
        'carRead': carRead,
        'carSnapshot': carSnapshot,
        'extra': extra,
        'checklist': checklist,
        'pdfPath': pdfPath,
      };

  factory InspectionRecord.fromJson(Map<String, dynamic> j) => InspectionRecord(
        id: j['id'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        plate: (j['plate'] ?? '') as String,
        customer: (j['customer'] ?? '') as String,
        vehicleName: (j['vehicleName'] ?? '') as String,
        vin: (j['vin'] ?? '') as String,
        carRead: (j['carRead'] ?? false) as bool,
        carSnapshot: Map<String, String>.from((j['carSnapshot'] ?? {}) as Map),
        extra: Map<String, dynamic>.from((j['extra'] ?? {}) as Map),
        checklist: Map<String, int>.from((j['checklist'] ?? {}) as Map),
        pdfPath: j['pdfPath'] as String?,
      );
}

class JobLineItem {
  String description;
  bool isLabour; // false = part
  double qty;
  double unitPrice; // EGP

  JobLineItem({
    this.description = '',
    this.isLabour = false,
    double qty = 1,
    double unitPrice = 0,
  })  : qty = qty < 0 ? 0 : qty,
        unitPrice = unitPrice < 0 ? 0 : unitPrice;

  double get total => (qty < 0 ? 0.0 : qty) * (unitPrice < 0 ? 0.0 : unitPrice);

  Map<String, dynamic> toJson() => {'d': description, 'l': isLabour, 'q': qty, 'p': unitPrice};
  factory JobLineItem.fromJson(Map<String, dynamic> j) => JobLineItem(
        description: (j['d'] ?? '') as String,
        isLabour: (j['l'] ?? false) as bool,
        qty: (((j['q'] ?? 1) as num).toDouble()).clamp(0, double.infinity).toDouble(),
        unitPrice: (((j['p'] ?? 0) as num).toDouble()).clamp(0, double.infinity).toDouble(),
      );
}

enum JobStatus { quote, approved, inProgress, done, delivered }

/// Point-in-time OBD summary attached to a JobCard as a Pre-Scan or Post-Scan proof.
class ScanSnapshot {
  final DateTime timestamp;
  final String vin;
  final List<String> dtcs;
  final bool milOn;
  final double? batteryVoltage;
  final int readinessReady;
  final int readinessIncomplete;
  final String freezeFrameSummary;
  final String note;

  const ScanSnapshot({
    required this.timestamp,
    this.vin = '',
    this.dtcs = const [],
    this.milOn = false,
    this.batteryVoltage,
    this.readinessReady = 0,
    this.readinessIncomplete = 0,
    this.freezeFrameSummary = '',
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'vin': vin,
        'dtcs': dtcs,
        'milOn': milOn,
        'batteryVoltage': batteryVoltage,
        'readinessReady': readinessReady,
        'readinessIncomplete': readinessIncomplete,
        'freezeFrameSummary': freezeFrameSummary,
        'note': note,
      };

  factory ScanSnapshot.fromJson(Map<String, dynamic> j) => ScanSnapshot(
        timestamp: DateTime.tryParse((j['timestamp'] ?? '').toString()) ?? DateTime.now(),
        vin: (j['vin'] ?? '') as String,
        dtcs: ((j['dtcs'] ?? const []) as List).map((e) => e.toString()).toList(),
        milOn: (j['milOn'] ?? false) as bool,
        batteryVoltage: (j['batteryVoltage'] as num?)?.toDouble(),
        readinessReady: (j['readinessReady'] as num?)?.toInt() ?? 0,
        readinessIncomplete: (j['readinessIncomplete'] as num?)?.toInt() ?? 0,
        freezeFrameSummary: (j['freezeFrameSummary'] ?? '') as String,
        note: (j['note'] ?? '') as String,
      );
}

/// Summary comparing pre-repair and post-repair scans on a JobCard.
class PrePostDiff {
  final List<String> resolvedDtcs;
  final List<String> remainingDtcs;
  final List<String> newDtcs;
  final bool milCleared;

  const PrePostDiff({
    required this.resolvedDtcs,
    required this.remainingDtcs,
    required this.newDtcs,
    required this.milCleared,
  });
}

/// Reusable Quick-Pick part or labour template stored in the workshop catalog.
class ServiceCatalogItem {
  final String id;
  final String name;
  final String nameAr;
  final bool isLabour;
  final double defaultQty;
  final double defaultPrice;
  final String category;

  ServiceCatalogItem({
    required this.id,
    required this.name,
    this.nameAr = '',
    this.isLabour = false,
    double defaultQty = 1,
    double defaultPrice = 0,
    this.category = 'General',
  })  : defaultQty = defaultQty < 0 ? 0 : defaultQty,
        defaultPrice = defaultPrice < 0 ? 0 : defaultPrice;

  String displayName(bool isAr) => isAr && nameAr.trim().isNotEmpty ? nameAr : name;

  JobLineItem toLineItem({bool isAr = false}) => JobLineItem(
        description: displayName(isAr),
        isLabour: isLabour,
        qty: defaultQty,
        unitPrice: defaultPrice,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'nameAr': nameAr,
        'isLabour': isLabour,
        'defaultQty': defaultQty,
        'defaultPrice': defaultPrice,
        'category': category,
      };

  factory ServiceCatalogItem.fromJson(Map<String, dynamic> j) => ServiceCatalogItem(
        id: (j['id'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        nameAr: (j['nameAr'] ?? '') as String,
        isLabour: (j['isLabour'] ?? false) as bool,
        defaultQty: (((j['defaultQty'] ?? 1) as num).toDouble()).clamp(0, double.infinity).toDouble(),
        defaultPrice: (((j['defaultPrice'] ?? 0) as num).toDouble()).clamp(0, double.infinity).toDouble(),
        category: (j['category'] ?? 'General') as String,
      );

  static List<ServiceCatalogItem> starterCatalog() => [
        ServiceCatalogItem(id: 'cat_diag', name: 'Full OBD2 Diagnostic Scan', nameAr: 'فحص كمبيوتر شامل OBD2', isLabour: true, defaultPrice: 300, category: 'Diagnostics'),
        ServiceCatalogItem(id: 'cat_throttle', name: 'Throttle Body Cleaning & Relearn', nameAr: 'تنظيف بوابة الهواء وتكويد السلانسيه', isLabour: true, defaultPrice: 350, category: 'Engine'),
        ServiceCatalogItem(id: 'cat_injector', name: 'Fuel Injector Ultrasonic Clean', nameAr: 'تنظيف رشاشات بالموجات', isLabour: true, defaultPrice: 600, category: 'Engine'),
        ServiceCatalogItem(id: 'cat_plugs', name: 'Spark Plugs Set Replacement', nameAr: 'طقم بوجيهات + مصنعية', isLabour: false, defaultQty: 4, defaultPrice: 250, category: 'Ignition'),
        ServiceCatalogItem(id: 'cat_oil_svc', name: '5W-30 Synthetic Oil + Filter Service', nameAr: 'تغيير زيت 5W-30 + فلتر زيت', isLabour: false, defaultPrice: 1450, category: 'Maintenance'),
        ServiceCatalogItem(id: 'cat_pads_f', name: 'Front Brake Pads + Caliper Clean', nameAr: 'تيل فرامل أمامي + تنظيف كاليبر', isLabour: false, defaultPrice: 950, category: 'Brakes'),
        ServiceCatalogItem(id: 'cat_epb_lab', name: 'EPB Rear Brake Service Labour', nameAr: 'مصنعية فرامل كهرباء EPB', isLabour: true, defaultPrice: 300, category: 'Brakes'),
        ServiceCatalogItem(id: 'cat_smoke', name: 'EVAP / Intake Smoke Leak Test', nameAr: 'اختبار تسريب هواء بجهاز الدخان', isLabour: true, defaultPrice: 400, category: 'Diagnostics'),
      ];
}

/// Follow-up maintenance reminder linked to a closed JobCard or customer vehicle.
class ServiceReminder {
  final String id;
  final String jobId;
  final String customer;
  final String phone;
  final String plate;
  final String vehicle;
  final String serviceTitle;
  final int? dueOdometerKm;
  final DateTime? dueDate;
  bool completed;

  ServiceReminder({
    required this.id,
    this.jobId = '',
    this.customer = '',
    this.phone = '',
    this.plate = '',
    this.vehicle = '',
    required this.serviceTitle,
    this.dueOdometerKm,
    this.dueDate,
    this.completed = false,
  });

  bool get isDueSoon => !completed && dueDate != null && !dueDate!.isAfter(DateTime.now().add(const Duration(days: 7)));

  bool get isOverdue => !completed && dueDate != null && dueDate!.isBefore(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'jobId': jobId,
        'customer': customer,
        'phone': phone,
        'plate': plate,
        'vehicle': vehicle,
        'serviceTitle': serviceTitle,
        'dueOdometerKm': dueOdometerKm,
        'dueDate': dueDate?.toIso8601String(),
        'completed': completed,
      };

  factory ServiceReminder.fromJson(Map<String, dynamic> j) => ServiceReminder(
        id: (j['id'] ?? '') as String,
        jobId: (j['jobId'] ?? '') as String,
        customer: (j['customer'] ?? '') as String,
        phone: (j['phone'] ?? '') as String,
        plate: (j['plate'] ?? '') as String,
        vehicle: (j['vehicle'] ?? '') as String,
        serviceTitle: (j['serviceTitle'] ?? '') as String,
        dueOdometerKm: (j['dueOdometerKm'] as num?)?.toInt(),
        dueDate: j['dueDate'] != null ? DateTime.tryParse(j['dueDate'].toString()) : null,
        completed: (j['completed'] ?? false) as bool,
      );
}

class JobCard {
  final String id;
  DateTime createdAt;
  String plate;
  String vin;
  String customer;
  String phone; // international format digits for WhatsApp, e.g. 201001234567
  String vehicle;
  String odometerKm;
  String complaint;
  String findings;
  JobStatus status;
  double discount; // EGP
  double vatPercent; // 0 by default; only what the user enters
  final List<JobLineItem> items;
  String? inspectionId;
  ScanSnapshot? preScan;
  ScanSnapshot? postScan;
  double paidAmount;
  String paymentMethod; // cash, instapay, card
  final List<String> photoPaths;
  String approvalNote;
  DateTime? approvedAt;

  JobCard({
    required this.id,
    DateTime? createdAt,
    this.plate = '',
    this.vin = '',
    this.customer = '',
    this.phone = '',
    this.vehicle = '',
    this.odometerKm = '',
    this.complaint = '',
    this.findings = '',
    this.status = JobStatus.quote,
    double discount = 0,
    double vatPercent = 0,
    List<JobLineItem>? items,
    this.inspectionId,
    this.preScan,
    this.postScan,
    double paidAmount = 0,
    this.paymentMethod = 'cash',
    List<String>? photoPaths,
    this.approvalNote = '',
    this.approvedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        discount = discount < 0 ? 0 : discount,
        vatPercent = vatPercent < 0 ? 0 : vatPercent,
        paidAmount = paidAmount < 0 ? 0 : paidAmount,
        items = items ?? [],
        photoPaths = photoPaths ?? [];

  double get subtotal => items.fold(0.0, (a, i) => a + i.total);
  double get partsTotal => items.where((i) => !i.isLabour).fold(0.0, (a, i) => a + i.total);
  double get labourTotal => items.where((i) => i.isLabour).fold(0.0, (a, i) => a + i.total);
  double get afterDiscount => (subtotal - (discount < 0 ? 0.0 : discount)).clamp(0, double.infinity).toDouble();
  double get vat => afterDiscount * (vatPercent < 0 ? 0.0 : vatPercent) / 100.0;
  double get total => afterDiscount + vat;
  double get balanceDue => (total - (paidAmount < 0 ? 0.0 : paidAmount)).clamp(0.0, double.infinity).toDouble();
  bool get isPaid => total > 0 && balanceDue <= 0.01;

  String get carKey {
    final v = vin.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (v.isNotEmpty && v != 'N/A' && v != 'UNKNOWN') return 'VIN:$v';
    final p = plate.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (p.isNotEmpty) return 'PLATE:$p';
    return 'UNKNOWN';
  }

  PrePostDiff? preVsPostDiff() {
    if (preScan == null || postScan == null) return null;
    final pre = preScan!.dtcs.toSet();
    final post = postScan!.dtcs.toSet();
    return PrePostDiff(
      resolvedDtcs: pre.difference(post).toList()..sort(),
      remainingDtcs: pre.intersection(post).toList()..sort(),
      newDtcs: post.difference(pre).toList()..sort(),
      milCleared: preScan!.milOn && !postScan!.milOn,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'plate': plate,
        'vin': vin,
        'customer': customer,
        'phone': phone,
        'vehicle': vehicle,
        'odometerKm': odometerKm,
        'complaint': complaint,
        'findings': findings,
        'status': status.index,
        'discount': discount,
        'vatPercent': vatPercent,
        'items': items.map((i) => i.toJson()).toList(),
        'inspectionId': inspectionId,
        if (preScan != null) 'preScan': preScan!.toJson(),
        if (postScan != null) 'postScan': postScan!.toJson(),
        'paidAmount': paidAmount,
        'paymentMethod': paymentMethod,
        if (photoPaths.isNotEmpty) 'photoPaths': photoPaths,
        'approvalNote': approvalNote,
        if (approvedAt != null) 'approvedAt': approvedAt!.toIso8601String(),
      };

  factory JobCard.fromJson(Map<String, dynamic> j) {
    final s = (j['status'] ?? 0) as int;
    return JobCard(
      id: j['id'] as String,
      createdAt: DateTime.parse(j['createdAt'] as String),
      plate: (j['plate'] ?? '') as String,
      vin: (j['vin'] ?? '') as String,
      customer: (j['customer'] ?? '') as String,
      phone: (j['phone'] ?? '') as String,
      vehicle: (j['vehicle'] ?? '') as String,
      odometerKm: (j['odometerKm'] ?? '') as String,
      complaint: (j['complaint'] ?? '') as String,
      findings: (j['findings'] ?? '') as String,
      status: JobStatus.values[s.clamp(0, JobStatus.values.length - 1)],
      discount: (((j['discount'] ?? 0) as num).toDouble()).clamp(0, double.infinity).toDouble(),
      vatPercent: (((j['vatPercent'] ?? 0) as num).toDouble()).clamp(0, double.infinity).toDouble(),
      items: ((j['items'] ?? const []) as List).map((e) => JobLineItem.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      inspectionId: j['inspectionId'] as String?,
      preScan: j['preScan'] is Map ? ScanSnapshot.fromJson(Map<String, dynamic>.from(j['preScan'] as Map)) : null,
      postScan: j['postScan'] is Map ? ScanSnapshot.fromJson(Map<String, dynamic>.from(j['postScan'] as Map)) : null,
      paidAmount: (((j['paidAmount'] ?? 0) as num).toDouble()).clamp(0, double.infinity).toDouble(),
      paymentMethod: (j['paymentMethod'] ?? 'cash') as String,
      photoPaths: ((j['photoPaths'] ?? const []) as List).map((e) => e.toString()).toList(),
      approvalNote: (j['approvalNote'] ?? '') as String,
      approvedAt: j['approvedAt'] != null ? DateTime.tryParse(j['approvedAt'].toString()) : null,
    );
  }
}
