import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'sermon_planner_my_v2.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            color_key TEXT NOT NULL,
            parent_id TEXT NOT NULL DEFAULT '',
            sort_order INTEGER NOT NULL DEFAULT 999,
            updated_at TEXT NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE sermons (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            category_id TEXT NOT NULL,
            subcategory_id TEXT NOT NULL DEFAULT '',
            reference TEXT NOT NULL DEFAULT '',
            quote TEXT NOT NULL DEFAULT '',
            outline TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            is_highlighted INTEGER NOT NULL DEFAULT 0,
            is_deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE schedules (
            id TEXT PRIMARY KEY,
            sermon_id TEXT NOT NULL,
            date TEXT NOT NULL,
            time TEXT NOT NULL DEFAULT '09:30',
            location TEXT NOT NULL,
            occasion TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL DEFAULT 'upcoming',
            updated_at TEXT NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        final ts = nowIso();
        final defaults = [
          SermonCategory(id: 'cat-01', name: 'မွေးနေ့', colorKey: 'amber', sortOrder: 1, updatedAt: ts),
          SermonCategory(id: 'cat-02', name: 'ကလေးကင်ပွန်းတပ်', colorKey: 'sky', sortOrder: 2, updatedAt: ts),
          SermonCategory(id: 'cat-03', name: 'သတို့သမီးအပ်နှင်း', colorKey: 'rose', sortOrder: 3, updatedAt: ts),
          SermonCategory(id: 'cat-04', name: 'မင်္ဂလာဆောင်', colorKey: 'rose', sortOrder: 4, updatedAt: ts),
          SermonCategory(id: 'cat-05', name: 'ကျန်းမာရေးဆုတောင်း', colorKey: 'emerald', sortOrder: 5, updatedAt: ts),
          SermonCategory(id: 'cat-06', name: 'ကျေးဇူးတော်ချီးမွမ်းခြင်းဆုတောင်း', colorKey: 'amber', sortOrder: 6, updatedAt: ts),
          SermonCategory(id: 'cat-07', name: 'အိမ်သစ်တက်ဆုတောင်းပွဲ', colorKey: 'teal', sortOrder: 7, updatedAt: ts),
          SermonCategory(id: 'cat-08', name: 'ဂုဏ်ပြု', colorKey: 'violet', sortOrder: 8, updatedAt: ts),
          SermonCategory(id: 'cat-09', name: 'လုပ်ငန်းအလွှဲအပြောင်း', colorKey: 'sky', sortOrder: 9, updatedAt: ts),
          SermonCategory(id: 'cat-10', name: 'မိုးကြိုး', colorKey: 'violet', sortOrder: 10, updatedAt: ts),
          SermonCategory(id: 'cat-11', name: 'နာရေး', colorKey: 'slate', sortOrder: 11, updatedAt: ts),
          SermonCategory(id: 'cat-12', name: 'အောက်မေ့သတိရဆုတောင်းပွဲ', colorKey: 'slate', sortOrder: 12, updatedAt: ts),
          SermonCategory(id: 'cat-13', name: 'ပြည်သူ့နီတိ', colorKey: 'teal', sortOrder: 13, updatedAt: ts),
          SermonCategory(id: 'cat-14', name: 'မိဘပညာပေး', colorKey: 'emerald', sortOrder: 14, updatedAt: ts),
          SermonCategory(id: 'cat-15', name: 'မိသားစုဆိုင်ရာ', colorKey: 'amber', sortOrder: 15, updatedAt: ts),
          SermonCategory(id: 'cat-16', name: 'အဟာရဆိုင်ရာ', colorKey: 'emerald', sortOrder: 16, updatedAt: ts),
          SermonCategory(id: 'cat-17', name: 'ခရစ္စမတ်ဒေသနာ', colorKey: 'rose', sortOrder: 17, updatedAt: ts),
          SermonCategory(id: 'cat-18', name: 'နှစ်သစ်ကူးဒေသနာ', colorKey: 'sky', sortOrder: 18, updatedAt: ts),
          SermonCategory(id: 'cat-19', name: 'ကောက်သစ်စားဆုတောင်းပွဲ', colorKey: 'amber', sortOrder: 19, updatedAt: ts),
          SermonCategory(id: 'cat-20', name: 'အိမ်ထောင်ဝတ်ပြုဒေသနာ', colorKey: 'teal', sortOrder: 20, updatedAt: ts),
          SermonCategory(id: 'cat-21', name: 'တနင်္ဂနွေဝတ်ပြုဒေသနာ', colorKey: 'violet', sortOrder: 21, updatedAt: ts),
        ];
        for (final cat in defaults) {
          await db.insert('categories', cat.toDbMap(), conflictAlgorithm: ConflictAlgorithm.replace);
        }
      },
    );
  }

  Future<List<SermonCategory>> getCategories({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'categories',
      where: includeDeleted ? null : 'is_deleted = 0',
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(SermonCategory.fromDbMap).toList();
  }

  Future<void> upsertCategory(SermonCategory cat) async {
    final db = await database;
    await db.insert('categories', cat.toDbMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> softDeleteCategory(String id) async {
    final db = await database;
    final ts = nowIso();
    await db.update(
      'categories',
      {'is_deleted': 1, 'updated_at': ts},
      where: 'id = ? OR parent_id = ?',
      whereArgs: [id, id],
    );
  }

  Future<List<Sermon>> getSermons({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'sermons',
      where: includeDeleted ? null : 'is_deleted = 0',
      orderBy: 'updated_at DESC',
    );
    return rows.map(Sermon.fromDbMap).toList();
  }

  Future<void> upsertSermon(Sermon sermon) async {
    final db = await database;
    await db.insert('sermons', sermon.toDbMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> softDeleteSermon(String id) async {
    final db = await database;
    final ts = nowIso();
    await db.update(
      'sermons',
      {'is_deleted': 1, 'updated_at': ts},
      where: 'id = ?',
      whereArgs: [id],
    );
    await db.update(
      'schedules',
      {'is_deleted': 1, 'updated_at': ts},
      where: 'sermon_id = ?',
      whereArgs: [id],
    );
  }

  Future<List<PreachSchedule>> getSchedules({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'schedules',
      where: includeDeleted ? null : 'is_deleted = 0',
      orderBy: 'date ASC, time ASC',
    );
    return rows.map(PreachSchedule.fromDbMap).toList();
  }

  Future<void> upsertSchedule(PreachSchedule schedule) async {
    final db = await database;
    await db.insert('schedules', schedule.toDbMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> softDeleteSchedule(String id) async {
    final db = await database;
    await db.update(
      'schedules',
      {'is_deleted': 1, 'updated_at': nowIso()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, dynamic>> exportAll({bool includeDeleted = true}) async {
    final cats = await getCategories(includeDeleted: includeDeleted);
    final sermons = await getSermons(includeDeleted: includeDeleted);
    final schedules = await getSchedules(includeDeleted: includeDeleted);
    return {
      'exported_at': nowIso(),
      'categories': cats.map((e) => e.toJson()).toList(),
      'sermons': sermons.map((e) => e.toJson()).toList(),
      'schedules': schedules.map((e) => e.toJson()).toList(),
    };
  }

  Future<void> mergeFromPayload(Map<String, dynamic> payload) async {
    final db = await database;

    Future<void> mergeTable(
      String table,
      List<dynamic>? incomingList,
      Map<String, dynamic> Function(Map<String, dynamic>) mapper,
    ) async {
      if (incomingList == null) return;
      final existingRows = await db.query(table);
      final existingById = {for (final r in existingRows) r['id'].toString(): r};

      for (final raw in incomingList) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);
        final id = (map['id'] ?? '').toString().trim();
        if (id.isEmpty) continue;

        final normalized = mapper(map);
        final incomingUpdated = (normalized['updated_at'] ?? '').toString();
        final local = existingById[id];
        if (local == null) {
          await db.insert(table, normalized, conflictAlgorithm: ConflictAlgorithm.replace);
        } else {
          final localUpdated = (local['updated_at'] ?? '').toString();
          if (incomingUpdated.compareTo(localUpdated) >= 0) {
            await db.insert(table, normalized, conflictAlgorithm: ConflictAlgorithm.replace);
          }
        }
      }
    }

    await mergeTable(
      'categories',
      payload['categories'] as List<dynamic>?,
      (m) => SermonCategory.fromDbMap(m).toDbMap(),
    );
    await mergeTable(
      'sermons',
      payload['sermons'] as List<dynamic>?,
      (m) => Sermon.fromDbMap(m).toDbMap(),
    );
    await mergeTable(
      'schedules',
      payload['schedules'] as List<dynamic>?,
      (m) => PreachSchedule.fromDbMap(m).toDbMap(),
    );
  }
}
