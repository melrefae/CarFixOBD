import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../../core/constants/feature_status.dart';

/// One brand/model-specific command record per docs/verification/PROTOCOL.md.
/// Commands with [status] != FeatureStatus.verified or empty [evidenceFile]
/// MUST NEVER execute as production workshop commands without Lab consent.
class VerifiedCommandEntry {
  final String id;
  final String brand;
  final String modelPattern;
  final int yearMin;
  final int yearMax;
  final String subsystem; // ABS, SRS, BCM, EPS, Oil, EPB, Throttle, SAS, BMS, DPF
  final String kind; // module_read | service_reset
  final String ecuAddress;
  final String rxFilter;
  final String requestBytes;
  final String expectedPrefix;
  final String notesEn;
  final String notesAr;
  final FeatureStatus status;
  final String evidenceFile;

  const VerifiedCommandEntry({
    required this.id,
    required this.brand,
    required this.modelPattern,
    required this.yearMin,
    required this.yearMax,
    required this.subsystem,
    required this.kind,
    required this.ecuAddress,
    required this.rxFilter,
    required this.requestBytes,
    required this.expectedPrefix,
    required this.notesEn,
    required this.notesAr,
    required this.status,
    required this.evidenceFile,
  });

  bool get isPromotedVerified =>
      status == FeatureStatus.verified &&
      evidenceFile.trim().isNotEmpty &&
      requestBytes.trim().isNotEmpty;

  bool matchesVehicle({String? make, String? model, int? year}) {
    final m = (make ?? '').trim().toLowerCase();
    final b = brand.trim().toLowerCase();
    if (b != 'generic can' && m.isNotEmpty && !m.contains(b) && !b.contains(m)) {
      return false;
    }
    if (year != null && (year < yearMin || year > yearMax)) {
      return false;
    }
    final mod = (model ?? '').trim();
    if (mod.isNotEmpty && modelPattern != '.*') {
      try {
        if (!RegExp(modelPattern, caseSensitive: false).hasMatch(mod)) {
          return false;
        }
      } catch (_) {}
    }
    return true;
  }

  factory VerifiedCommandEntry.fromJson(Map<String, dynamic> j) {
    final rawStatus = (j['status'] ?? 'unverified').toString();
    final st = rawStatus == 'verified'
        ? FeatureStatus.verified
        : (rawStatus == 'partiallyVerified' ? FeatureStatus.partiallyVerified : FeatureStatus.unverified);
    return VerifiedCommandEntry(
      id: (j['id'] ?? '').toString(),
      brand: (j['brand'] ?? '').toString(),
      modelPattern: (j['modelPattern'] ?? '.*').toString(),
      yearMin: (j['yearMin'] as num?)?.toInt() ?? 1996,
      yearMax: (j['yearMax'] as num?)?.toInt() ?? 2030,
      subsystem: (j['subsystem'] ?? '').toString(),
      kind: (j['kind'] ?? 'module_read').toString(),
      ecuAddress: (j['ecuAddress'] ?? '').toString(),
      rxFilter: (j['rxFilter'] ?? '').toString(),
      requestBytes: (j['requestBytes'] ?? '').toString(),
      expectedPrefix: (j['expectedPrefix'] ?? '').toString(),
      notesEn: (j['notesEn'] ?? '').toString(),
      notesAr: (j['notesAr'] ?? '').toString(),
      status: st,
      evidenceFile: (j['evidenceFile'] ?? '').toString(),
    );
  }
}

/// Loader & query gate over assets/databases/verified_commands.json.
class VerifiedCommandRegistry {
  static List<VerifiedCommandEntry>? _cache;

  static Future<List<VerifiedCommandEntry>> loadAll({String? jsonOverride}) async {
    if (jsonOverride != null) {
      return _parse(jsonOverride);
    }
    if (_cache != null) return _cache!;
    try {
      final raw = await rootBundle.loadString('assets/databases/verified_commands.json');
      _cache = _parse(raw);
    } catch (_) {
      _cache = const [];
    }
    return _cache!;
  }

  static List<VerifiedCommandEntry> _parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((e) => VerifiedCommandEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Returns ONLY commands verified with real-car evidence on the given vehicle.
  static Future<List<VerifiedCommandEntry>> verifiedFor({
    String? make,
    String? model,
    int? year,
    String? kind,
    String? jsonOverride,
  }) async {
    final all = await loadAll(jsonOverride: jsonOverride);
    return all.where((e) {
      if (!e.isPromotedVerified) return false;
      if (kind != null && e.kind != kind) return false;
      return e.matchesVehicle(make: make, model: model, year: year);
    }).toList();
  }

  /// Lists candidate slots (including unverified) for display in diagnostics/Lab status cards.
  static Future<List<VerifiedCommandEntry>> candidatesFor({
    String? make,
    String? model,
    int? year,
    String? kind,
    String? jsonOverride,
  }) async {
    final all = await loadAll(jsonOverride: jsonOverride);
    return all.where((e) {
      if (kind != null && e.kind != kind) return false;
      return e.matchesVehicle(make: make, model: model, year: year);
    }).toList();
  }
}
