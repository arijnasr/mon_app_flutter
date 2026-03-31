import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _db;

  Future<Database> get database async {
    _db ??= await initDB();
    return _db!;
  }

  Future<Database> initDB() async {
    final path = join(await getDatabasesPath(), 'media.db');

    return await openDatabase(
      path,
      version: 3, // 🔥 augmenter version
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE media(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            path TEXT,
            type TEXT,
            description TEXT,
            embedding TEXT,
            date TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute("ALTER TABLE media ADD COLUMN type TEXT");
        }
        if (oldVersion < 3) {
          await db.execute("ALTER TABLE media ADD COLUMN date TEXT");
        }
      },
    );
  }

  Future<int> insert(Map<String, Object?> data) async {
    final dbClient = await database;
    return await dbClient.insert('media', data);
  }

  Future<List<Map<String, Object?>>> getAll() async {
    final dbClient = await database;
    return await dbClient.query('media');
  }
}