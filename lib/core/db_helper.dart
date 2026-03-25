import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class DBHelper {
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await initDB();
    return _db!;
  }

  Future<Database> initDB() async {
    final path = p.join(await getDatabasesPath(), 'media.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE media(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            path TEXT,
            description TEXT,
            embedding TEXT
          )
        ''');
      },
    );
  }

  Future<int> insert(String path, String desc, String emb) async {
    final dbClient = await database;

    return await dbClient.insert('media', {
      'path': path,
      'description': desc,
      'embedding': emb,
    });
  }

  Future<List<Map<String, dynamic>>> getAll() async {
    final dbClient = await database;
    return await dbClient.query('media', orderBy: 'id DESC');
  }

  Future<int> delete(int id) async {
    final dbClient = await database;

    return await dbClient.delete(
      'media',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}