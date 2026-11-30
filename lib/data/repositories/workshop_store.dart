import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/workshop_records.dart';
import 'workshop_database.dart';

/// Local storage for saved inspections, wizard draft, job cards, parts catalog, and reminders.
/// Backed by indexed SQLite ([WorkshopDatabase]) on device with PDF files in app documents.
class WorkshopStore {
  static const _kDraft = 'ws_wizard_draft_v1';

  static Future<List<InspectionRecord>> inspections() => WorkshopDatabase.inspections();

  static Future<void> saveInspection(InspectionRecord r) => WorkshopDatabase.saveInspection(r);

  static Future<void> deleteInspection(String id) async {
    final pdf = await WorkshopDatabase.deleteInspection(id);
    if (pdf != null) {
      try {
        await File(pdf).delete();
      } catch (_) {}
    }
  }

  static Future<String> savePdf(String id, List<int> bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    final d = Directory('${dir.path}/inspections');
    if (!await d.exists()) await d.create(recursive: true);
    final f = File('${d.path}/$id.pdf');
    await f.writeAsBytes(bytes, flush: true);
    return f.path;
  }

  // ---- wizard draft ----
  static Future<Map<String, dynamic>?> loadDraft() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_kDraft);
    if (s == null) return null;
    try {
      return jsonDecode(s) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveDraft(Map<String, dynamic> d) async =>
      (await SharedPreferences.getInstance()).setString(_kDraft, jsonEncode(d));

  static Future<void> clearDraft() async => (await SharedPreferences.getInstance()).remove(_kDraft);

  // ---- job cards ----
  static Future<List<JobCard>> jobs() => WorkshopDatabase.jobs();

  static Future<void> saveJob(JobCard j) => WorkshopDatabase.saveJob(j);

  static Future<void> deleteJob(String id) => WorkshopDatabase.deleteJob(id);

  /// Finds the most recent non-delivered job card matching VIN first, then plate.
  static Future<JobCard?> activeJobForVehicle({String? vin, String? plate}) async {
    final all = await jobs();
    final normVin = (vin ?? '').trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    final normPlate = (plate ?? '').trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    final hasVin = normVin.isNotEmpty && normVin != 'N/A' && normVin != 'UNKNOWN';
    final hasPlate = normPlate.isNotEmpty;
    if (!hasVin && !hasPlate) return null;

    for (final j in all) {
      if (j.status == JobStatus.delivered) continue;
      final jv = j.vin.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
      final jp = j.plate.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
      if (hasVin && jv == normVin) return j;
      if (hasPlate && jp == normPlate) return j;
    }
    return null;
  }

  // ---- parts & labour catalog ----
  static Future<List<ServiceCatalogItem>> catalog() => WorkshopDatabase.catalog();

  static Future<void> saveCatalogItem(ServiceCatalogItem item) => WorkshopDatabase.saveCatalogItem(item);

  static Future<void> deleteCatalogItem(String id) => WorkshopDatabase.deleteCatalogItem(id);

  // ---- service reminders ----
  static Future<List<ServiceReminder>> reminders() => WorkshopDatabase.reminders();

  static Future<void> saveReminder(ServiceReminder rem) => WorkshopDatabase.saveReminder(rem);

  static Future<void> deleteReminder(String id) => WorkshopDatabase.deleteReminder(id);

  static String newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);
}
