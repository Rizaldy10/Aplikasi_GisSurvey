import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/point_model.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  DatabaseService._internal();

  factory DatabaseService() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Mencari lokasi penyimpanan di HP
    String path = join(await getDatabasesPath(), 'survey_database.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        // Membuat tabel saat aplikasi pertama kali dijalankan
        return db.execute('''
          CREATE TABLE points(
            id TEXT PRIMARY KEY,
            latitude REAL,
            longitude REAL,
            altitude REAL,
            name TEXT,
            category TEXT,
            timestamp TEXT,
            photoPath TEXT,
            imagePath TEXT
          )
          ''');
      },
    );
  }

  // Fungsi untuk menyimpan titik hasil SHOOT
  Future<void> insertPoint(PointModel point) async {
    final db = await database;
    await db.insert(
      'points',
      point.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Fungsi untuk mengambil semua data yang sudah disurvei
  Future<List<PointModel>> getAllPoints() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('points');

    return List.generate(maps.length, (i) {
      return PointModel.fromMap(maps[i]);
    });
  }

  // PERBAIKAN: Fungsi hapus data berdasarkan ID
  Future<void> deletePoint(String id) async {
    final db = await database; // Ambil instance database
    await db.delete('points', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updatePoint(PointModel point) async {
    final db = await database;
    return await db.update(
      'points',
      point.toMap(),
      where: 'id = ?',
      whereArgs: [point.id],
    );
  }
}
