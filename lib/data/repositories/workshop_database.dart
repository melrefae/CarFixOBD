import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/inspection_report.dart';
import '../models/workshop_records.dart';

/// Unified SQLite-backed workshop storage with indexed tables and one-time
/// migration from legacy SharedPreferences JSON lists.
///
/// Falls back cleanly to SharedPreferences when running under Dart VM host tests
/// where native sqflite platform channels are unavailable.
class WorkshopDatabase {
  static const _dbName = 'autospect_workshop.db';
  static const _dbVersion = 1;

  static const kInspectionsPref = 'ws_inspections_v1';
  static const kJobsPref = 'ws_jobcards_v1';
  static const kCatalogPref = 'ws_catalog_v1';
  static const kRemindersPref = 'ws_reminders_v1';
  static const kReportsPref = 'workshop_saved_reports';
  static const _kMigrated = 'ws_sqlite_migrated_v1';
  static const _kCatalogSeeded = 'ws_catalog_seeded_v1';

  static Database? _db;
  static bool _nativeUnavailable = false;

  static bool get _isHostTest =>
      _nativeUnavailable || Platform.environment.containsKey('FLUTTER_TEST');

  static Future<Database?> _getDb() async {
    if (_isHostTest) return null;
    if (_db != null && _db!.isOpen) return _db;
    try {
      final dbDir = await getDatabasesPath();
      final dbPath = p.join(dbDir, _dbName);
      final db = await openDatabase(
        dbPath,
        version: _dbVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE inspections (
              id TEXT PRIMARY KEY,
              created_at TEXT NOT NULL,
              car_key TEXT NOT NULL,
              json TEXT NOT NULL
            )
          ''');
          await db.execute('CREATE INDEX idx_inspections_created ON inspections(created_at DESC)');
          await db.execute('CREATE INDEX idx_inspections_car ON inspections(car_key)');

          await db.execute('''
            CREATE TABLE job_cards (
              id TEXT PRIMARY KEY,
              created_at TEXT NOT NULL,
              car_key TEXT NOT NULL,
              status INTEGER NOT NULL,
              json TEXT NOT NULL
            )
          ''');
          await db.execute('CREATE INDEX idx_jobs_created ON job_cards(created_at DESC)');
          await db.execute('CREATE INDEX idx_jobs_status ON job_cards(status)');

          await db.execute('''
            CREATE TABLE parts_catalog (
              id TEXT PRIMARY KEY,
              sort_order INTEGER NOT NULL,
              json TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE service_reminders (
              id TEXT PRIMARY KEY,
              completed INTEGER NOT NULL,
              due_date TEXT,
              json TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE saved_reports (
              id TEXT PRIMARY KEY,
              timestamp TEXT NOT NULL,
              vin TEXT NOT NULL,
              plate TEXT NOT NULL,
              json TEXT NOT NULL
            )
          ''');
          await db.execute('CREATE INDEX idx_reports_ts ON saved_reports(timestamp DESC)');
        },
      );
      _db = db;
      await _migrateLegacyPrefsIfNeeded(db);
      return db;
    } on MissingPluginException {
      _nativeUnavailable = true;
      return null;
    } catch (_) {
      _nativeUnavailable = true;
      return null;
    }
  }

  static Future<void> _migrateLegacyPrefsIfNeeded(Database db) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kMigrated) == true) return;

    await db.transaction((txn) async {
      for (final raw in prefs.getStringList(kInspectionsPref) ?? const <String>[]) {
        try {
          final m = jsonDecode(raw) as Map<String, dynamic>;
          final rec = InspectionRecord.fromJson(m);
          await txn.insert(
            'inspections',
            {
              'id': rec.id,
              'created_at': rec.createdAt.toIso8601String(),
              'car_key': rec.carKey,
              'json': raw,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        } catch (_) {}
      }

      for (final raw in prefs.getStringList(kJobsPref) ?? const <String>[]) {
        try {
          final m = jsonDecode(raw) as Map<String, dynamic>;
          final job = JobCard.fromJson(m);
          await txn.insert(
            'job_cards',
            {
              'id': job.id,
              'created_at': job.createdAt.toIso8601String(),
              'car_key': job.carKey,
              'status': job.status.index,
              'json': raw,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        } catch (_) {}
      }

      var idx = 0;
      for (final raw in prefs.getStringList(kCatalogPref) ?? const <String>[]) {
        try {
          final m = jsonDecode(raw) as Map<String, dynamic>;
          final item = ServiceCatalogItem.fromJson(m);
          await txn.insert(
            'parts_catalog',
            {'id': item.id, 'sort_order': idx++, 'json': raw},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        } catch (_) {}
      }

      for (final raw in prefs.getStringList(kRemindersPref) ?? const <String>[]) {
        try {
          final m = jsonDecode(raw) as Map<String, dynamic>;
          final rem = ServiceReminder.fromJson(m);
          await txn.insert(
            'service_reminders',
            {
              'id': rem.id,
              'completed': rem.completed ? 1 : 0,
              'due_date': rem.dueDate?.toIso8601String(),
              'json': raw,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        } catch (_) {}
      }

      for (final raw in prefs.getStringList(kReportsPref) ?? const <String>[]) {
        try {
          final m = jsonDecode(raw) as Map<String, dynamic>;
          final rep = InspectionReport.fromJson(m);
          await txn.insert(
            'saved_reports',
            {
              'id': rep.id,
              'timestamp': rep.timestamp.toIso8601String(),
              'vin': rep.vin,
              'plate': rep.plateNumber,
              'json': raw,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        } catch (_) {}
      }
    });

    await prefs.setBool(_kMigrated, true);
  }

  // ---- Inspections ----

  static Future<List<InspectionRecord>> inspections() async {
    final db = await _getDb();
    if (db != null) {
      final rows = await db.query('inspections', orderBy: 'created_at DESC');
      final out = <InspectionRecord>[];
      for (final r in rows) {
        try {
          out.add(InspectionRecord.fromJson(jsonDecode(r['json'] as String) as Map<String, dynamic>));
        } catch (_) {}
      }
      return out;
    }

    final p = await SharedPreferences.getInstance();
    final out = <InspectionRecord>[];
    for (final s in p.getStringList(kInspectionsPref) ?? const <String>[]) {
      try {
        out.add(InspectionRecord.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  static Future<void> saveInspection(InspectionRecord r) async {
    final encoded = jsonEncode(r.toJson());
    final db = await _getDb();
    if (db != null) {
      await db.insert(
        'inspections',
        {
          'id': r.id,
          'created_at': r.createdAt.toIso8601String(),
          'car_key': r.carKey,
          'json': encoded,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return;
    }

    final p = await SharedPreferences.getInstance();
    final raw = List<String>.from(p.getStringList(kInspectionsPref) ?? const []);
    raw.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == r.id;
      } catch (_) {
        return false;
      }
    });
    raw.add(encoded);
    await p.setStringList(kInspectionsPref, raw);
  }

  static Future<String?> deleteInspection(String id) async {
    String? pdf;
    final db = await _getDb();
    if (db != null) {
      final existing = await db.query('inspections', where: 'id = ?', whereArgs: [id], limit: 1);
      if (existing.isNotEmpty) {
        try {
          final m = jsonDecode(existing.first['json'] as String) as Map;
          pdf = m['pdfPath'] as String?;
        } catch (_) {}
      }
      await db.delete('inspections', where: 'id = ?', whereArgs: [id]);
      return pdf;
    }

    final p = await SharedPreferences.getInstance();
    final raw = List<String>.from(p.getStringList(kInspectionsPref) ?? const []);
    raw.removeWhere((s) {
      try {
        final m = jsonDecode(s) as Map;
        if (m['id'] == id) {
          pdf = m['pdfPath'] as String?;
          return true;
        }
      } catch (_) {}
      return false;
    });
    await p.setStringList(kInspectionsPref, raw);
    return pdf;
  }

  // ---- Job Cards ----

  static Future<List<JobCard>> jobs() async {
    final db = await _getDb();
    if (db != null) {
      final rows = await db.query('job_cards', orderBy: 'created_at DESC');
      final out = <JobCard>[];
      for (final r in rows) {
        try {
          out.add(JobCard.fromJson(jsonDecode(r['json'] as String) as Map<String, dynamic>));
        } catch (_) {}
      }
      return out;
    }

    final p = await SharedPreferences.getInstance();
    final out = <JobCard>[];
    for (final s in p.getStringList(kJobsPref) ?? const <String>[]) {
      try {
        out.add(JobCard.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  static Future<void> saveJob(JobCard j) async {
    final encoded = jsonEncode(j.toJson());
    final db = await _getDb();
    if (db != null) {
      await db.insert(
        'job_cards',
        {
          'id': j.id,
          'created_at': j.createdAt.toIso8601String(),
          'car_key': j.carKey,
          'status': j.status.index,
          'json': encoded,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return;
    }

    final p = await SharedPreferences.getInstance();
    final raw = List<String>.from(p.getStringList(kJobsPref) ?? const []);
    raw.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == j.id;
      } catch (_) {
        return false;
      }
    });
    raw.add(encoded);
    await p.setStringList(kJobsPref, raw);
  }

  static Future<void> deleteJob(String id) async {
    final db = await _getDb();
    if (db != null) {
      await db.delete('job_cards', where: 'id = ?', whereArgs: [id]);
      return;
    }

    final p = await SharedPreferences.getInstance();
    final raw = List<String>.from(p.getStringList(kJobsPref) ?? const []);
    raw.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == id;
      } catch (_) {
        return false;
      }
    });
    await p.setStringList(kJobsPref, raw);
  }

  // ---- Parts & Labour Catalog ----

  static Future<List<ServiceCatalogItem>> catalog() async {
    final prefs = await SharedPreferences.getInstance();
    final db = await _getDb();
    if (db != null) {
      final rows = await db.query('parts_catalog', orderBy: 'sort_order ASC');
      if (rows.isEmpty && prefs.getBool(_kCatalogSeeded) != true) {
        final starter = ServiceCatalogItem.starterCatalog();
        for (var i = 0; i < starter.length; i++) {
          await db.insert('parts_catalog', {
            'id': starter[i].id,
            'sort_order': i,
            'json': jsonEncode(starter[i].toJson()),
          });
        }
        await prefs.setBool(_kCatalogSeeded, true);
        return starter;
      }
      final out = <ServiceCatalogItem>[];
      for (final r in rows) {
        try {
          out.add(ServiceCatalogItem.fromJson(jsonDecode(r['json'] as String) as Map<String, dynamic>));
        } catch (_) {}
      }
      return out;
    }

    final raw = prefs.getStringList(kCatalogPref);
    if (raw == null && prefs.getBool(_kCatalogSeeded) != true) {
      final starter = ServiceCatalogItem.starterCatalog();
      await prefs.setStringList(kCatalogPref, starter.map((e) => jsonEncode(e.toJson())).toList());
      await prefs.setBool(_kCatalogSeeded, true);
      return starter;
    }
    final out = <ServiceCatalogItem>[];
    for (final s in raw ?? const <String>[]) {
      try {
        out.add(ServiceCatalogItem.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  }

  static Future<void> saveCatalogItem(ServiceCatalogItem item) async {
    final encoded = jsonEncode(item.toJson());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kCatalogSeeded, true);

    final db = await _getDb();
    if (db != null) {
      final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM parts_catalog')) ?? 0;
      await db.insert(
        'parts_catalog',
        {'id': item.id, 'sort_order': count, 'json': encoded},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return;
    }

    final raw = List<String>.from(prefs.getStringList(kCatalogPref) ?? const []);
    raw.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == item.id;
      } catch (_) {
        return false;
      }
    });
    raw.add(encoded);
    await prefs.setStringList(kCatalogPref, raw);
  }

  static Future<void> deleteCatalogItem(String id) async {
    final db = await _getDb();
    if (db != null) {
      await db.delete('parts_catalog', where: 'id = ?', whereArgs: [id]);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = List<String>.from(prefs.getStringList(kCatalogPref) ?? const []);
    raw.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == id;
      } catch (_) {
        return false;
      }
    });
    await prefs.setStringList(kCatalogPref, raw);
  }

  // ---- Service Reminders ----

  static Future<List<ServiceReminder>> reminders() async {
    final db = await _getDb();
    if (db != null) {
      final rows = await db.query('service_reminders', orderBy: 'completed ASC, due_date ASC');
      final out = <ServiceReminder>[];
      for (final r in rows) {
        try {
          out.add(ServiceReminder.fromJson(jsonDecode(r['json'] as String) as Map<String, dynamic>));
        } catch (_) {}
      }
      return out;
    }

    final p = await SharedPreferences.getInstance();
    final out = <ServiceReminder>[];
    for (final s in p.getStringList(kRemindersPref) ?? const <String>[]) {
      try {
        out.add(ServiceReminder.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    out.sort((a, b) {
      if (a.completed != b.completed) return a.completed ? 1 : -1;
      final da = a.dueDate ?? DateTime(2100);
      final db2 = b.dueDate ?? DateTime(2100);
      return da.compareTo(db2);
    });
    return out;
  }

  static Future<void> saveReminder(ServiceReminder rem) async {
    final encoded = jsonEncode(rem.toJson());
    final db = await _getDb();
    if (db != null) {
      await db.insert(
        'service_reminders',
        {
          'id': rem.id,
          'completed': rem.completed ? 1 : 0,
          'due_date': rem.dueDate?.toIso8601String(),
          'json': encoded,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return;
    }

    final p = await SharedPreferences.getInstance();
    final raw = List<String>.from(p.getStringList(kRemindersPref) ?? const []);
    raw.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == rem.id;
      } catch (_) {
        return false;
      }
    });
    raw.add(encoded);
    await p.setStringList(kRemindersPref, raw);
  }

  static Future<void> deleteReminder(String id) async {
    final db = await _getDb();
    if (db != null) {
      await db.delete('service_reminders', where: 'id = ?', whereArgs: [id]);
      return;
    }

    final p = await SharedPreferences.getInstance();
    final raw = List<String>.from(p.getStringList(kRemindersPref) ?? const []);
    raw.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == id;
      } catch (_) {
        return false;
      }
    });
    await p.setStringList(kRemindersPref, raw);
  }

  // ---- Saved Reports (InspectionReport) ----

  static Future<List<InspectionReport>> savedReports() async {
    final db = await _getDb();
    if (db != null) {
      final rows = await db.query('saved_reports', orderBy: 'timestamp DESC');
      final out = <InspectionReport>[];
      for (final r in rows) {
        try {
          out.add(InspectionReport.fromJson(jsonDecode(r['json'] as String) as Map<String, dynamic>));
        } catch (_) {}
      }
      return out;
    }

    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(kReportsPref) ?? const [];
    final out = <InspectionReport>[];
    for (final str in jsonList) {
      try {
        out.add(InspectionReport.fromJson(jsonDecode(str) as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  }

  static Future<void> saveReport(InspectionReport report) async {
    final encoded = jsonEncode(report.toJson());
    final db = await _getDb();
    if (db != null) {
      await db.insert(
        'saved_reports',
        {
          'id': report.id,
          'timestamp': report.timestamp.toIso8601String(),
          'vin': report.vin,
          'plate': report.plateNumber,
          'json': encoded,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final list = List<String>.from(prefs.getStringList(kReportsPref) ?? const []);
    list.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == report.id;
      } catch (_) {
        return false;
      }
    });
    list.insert(0, encoded);
    await prefs.setStringList(kReportsPref, list);
  }

  static Future<void> deleteReport(String id) async {
    final db = await _getDb();
    if (db != null) {
      await db.delete('saved_reports', where: 'id = ?', whereArgs: [id]);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final list = List<String>.from(prefs.getStringList(kReportsPref) ?? const []);
    list.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map)['id'] == id;
      } catch (_) {
        return false;
      }
    });
    await prefs.setStringList(kReportsPref, list);
  }
}
