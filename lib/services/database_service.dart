import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

/// Database service for offline storage of user data and analysis results
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;
  static const int _maxHistoryItems = 100;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'rice_quality.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create user_profiles table
    await db.execute('''
      CREATE TABLE user_profiles (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        role TEXT NOT NULL,
        organization TEXT,
        created_at TEXT NOT NULL,
        has_accepted_disclaimer INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Create rice_analyses table (Schema Version 2)
    await _createAnalysesTable(db);

    // Create indexes
    await _createIndexes(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Migrate from v1 to v2: Recreate rice_analyses table to handle column changes
      // (Simplified migration: drop and recreate, as column types/names changed significantly)
      await db.execute('DROP TABLE IF EXISTS rice_analyses');
      await _createAnalysesTable(db);
      await _createIndexes(db);
    }
  }

  Future<void> _createAnalysesTable(Database db) async {
    await db.execute('''
      CREATE TABLE rice_analyses (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        image_path TEXT NOT NULL,
        analysis_date TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        model_version TEXT NOT NULL,
        total_grain_count INTEGER NOT NULL,
        broken_grain_count INTEGER NOT NULL,
        long_grain_count INTEGER NOT NULL,
        medium_grain_count INTEGER NOT NULL,
        black_count INTEGER NOT NULL,
        chalky_count INTEGER NOT NULL,
        red_count INTEGER NOT NULL,
        yellow_count INTEGER NOT NULL,
        green_count INTEGER NOT NULL,
        average_length REAL NOT NULL,
        average_width REAL NOT NULL,
        length_width_ratio REAL NOT NULL,
        lab_l REAL NOT NULL,
        lab_a REAL NOT NULL,
        lab_b REAL NOT NULL,
        milling_grade TEXT NOT NULL,
        grain_shape_class TEXT NOT NULL,
        grain_length_class TEXT NOT NULL,
        chalkiness_status TEXT NOT NULL,
        consistency_status TEXT NOT NULL,
        quality_warnings TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES user_profiles (id)
      )
    ''');
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_analyses_date ON rice_analyses (analysis_date DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_analyses_user ON rice_analyses (user_id)',
    );
  }

  // ==================== User Profile Methods ====================

  Future<void> insertUserProfile(UserProfile profile) async {
    final db = await database;
    await db.insert(
      'user_profiles',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserProfile?> getUserProfile(String id) async {
    final db = await database;
    final maps = await db.query(
      'user_profiles',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return UserProfile.fromMap(maps.first);
    }
    return null;
  }

  Future<UserProfile?> getCurrentUser() async {
    final db = await database;
    final maps = await db.query(
      'user_profiles',
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return UserProfile.fromMap(maps.first);
    }
    return null;
  }

  Future<void> updateUserProfile(UserProfile profile) async {
    final db = await database;
    await db.update(
      'user_profiles',
      profile.toMap(),
      where: 'id = ?',
      whereArgs: [profile.id],
    );
  }

  Future<void> updateDisclaimerAcceptance(String userId, bool accepted) async {
    final db = await database;
    await db.update(
      'user_profiles',
      {'has_accepted_disclaimer': accepted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  // ==================== Rice Analysis Methods ====================

  Future<void> insertAnalysis(RiceAnalysis analysis) async {
    final db = await database;
    await db.insert(
      'rice_analyses',
      analysis.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Maintain history limit
    await _enforceHistoryLimit();
  }

  Future<void> _enforceHistoryLimit() async {
    final db = await database;
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM rice_analyses'),
        ) ??
        0;

    if (count > _maxHistoryItems) {
      // Delete oldest records beyond limit
      await db.rawDelete(
        '''
        DELETE FROM rice_analyses 
        WHERE id IN (
          SELECT id FROM rice_analyses 
          ORDER BY analysis_date ASC 
          LIMIT ?
        )
      ''',
        [count - _maxHistoryItems],
      );
    }
  }

  Future<List<RiceAnalysis>> getAnalysisHistory({
    String? userId,
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await database;
    final maps = await db.query(
      'rice_analyses',
      where: userId != null ? 'user_id = ?' : null,
      whereArgs: userId != null ? [userId] : null,
      orderBy: 'analysis_date DESC',
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => RiceAnalysis.fromMap(map)).toList();
  }

  Future<RiceAnalysis?> getAnalysis(String id) async {
    final db = await database;
    final maps = await db.query(
      'rice_analyses',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return RiceAnalysis.fromMap(maps.first);
    }
    return null;
  }

  Future<void> deleteAnalysis(String id) async {
    final db = await database;
    await db.delete('rice_analyses', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getAnalysisCount({String? userId}) async {
    final db = await database;
    final result = await db.rawQuery(
      userId != null
          ? 'SELECT COUNT(*) FROM rice_analyses WHERE user_id = ?'
          : 'SELECT COUNT(*) FROM rice_analyses',
      userId != null ? [userId] : null,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Export all analyses to CSV format
  Future<String> exportToCsv({String? userId}) async {
    final analyses = await getAnalysisHistory(userId: userId, limit: 1000);

    final buffer = StringBuffer();
    buffer.writeln(RiceAnalysis.csvHeader);

    for (final analysis in analyses) {
      buffer.writeln(analysis.toCsvRow());
    }

    return buffer.toString();
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
