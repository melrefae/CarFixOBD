import '../models/inspection_report.dart';
import 'workshop_database.dart';

/// مستودع حفظ وأرشفة كروت وتقارير الفحص محلياً
class ReportRepository {
  final List<InspectionReport> _cachedReports = [];

  List<InspectionReport> get reports => List.unmodifiable(_cachedReports);

  /// جلب كافة التقارير المخزنة
  Future<List<InspectionReport>> getReports() => loadReports();
  Future<List<InspectionReport>> getAllReports() => loadReports();

  /// تحميل التقارير المخزنة
  Future<List<InspectionReport>> loadReports() async {
    try {
      final loaded = await WorkshopDatabase.savedReports();
      _cachedReports
        ..clear()
        ..addAll(loaded);
    } catch (_) {}
    return _cachedReports;
  }

  /// حفظ تقرير فحص جديد
  Future<void> saveReport(InspectionReport report) async {
    _cachedReports.removeWhere((r) => r.id == report.id);
    _cachedReports.insert(0, report);
    try {
      await WorkshopDatabase.saveReport(report);
    } catch (_) {}
  }

  /// حذف تقرير
  Future<void> deleteReport(String id) async {
    _cachedReports.removeWhere((r) => r.id == id);
    try {
      await WorkshopDatabase.deleteReport(id);
    } catch (_) {}
  }
}
