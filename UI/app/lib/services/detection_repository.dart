import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/saved_detection.dart';

/// Contrat de persistance locale des détections.
abstract interface class DetectionRepository {
  Future<void> save(SavedDetection detection);
  Future<List<SavedDetection>> getAll();
  Future<void> delete(int id);
}

/// Implémentation SQLite locale via `sqflite`.
class SqliteDetectionRepository implements DetectionRepository {
  static const String _dbName = 'road_damage.db';
  static const String _tableName = 'detections';

  Database? _database;

  Future<Database> get _db async {
    if (_database != null) return _database!;
    final dbPath = p.join(await getDatabasesPath(), _dbName);
    _database = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            label TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            detected_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  @override
  Future<void> save(SavedDetection detection) async {
    final db = await _db;
    await db.insert(_tableName, detection.toMap());
  }

  @override
  Future<List<SavedDetection>> getAll() async {
    final db = await _db;
    final rows = await db.query(_tableName, orderBy: 'detected_at DESC');
    return rows.map(SavedDetection.fromMap).toList(growable: false);
  }

  @override
  Future<void> delete(int id) async {
    final db = await _db;
    await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }
}
