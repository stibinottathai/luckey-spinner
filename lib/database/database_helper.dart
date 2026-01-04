import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/participant.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('participants.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE participants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      )
    ''');

    // Insert default participants
    final defaultParticipants = ['Alice', 'Bob', 'Charlie'];

    for (final name in defaultParticipants) {
      await db.insert('participants', {'name': name});
    }
  }

  Future<List<Participant>> getAllParticipants() async {
    final db = await database;
    final result = await db.query('participants', orderBy: 'id ASC');
    return result.map((map) => Participant.fromMap(map)).toList();
  }

  Future<Participant> insertParticipant(Participant participant) async {
    final db = await database;
    final id = await db.insert('participants', participant.toMap());
    return participant.copyWith(id: id);
  }

  Future<int> updateParticipant(Participant participant) async {
    final db = await database;
    return db.update(
      'participants',
      participant.toMap(),
      where: 'id = ?',
      whereArgs: [participant.id],
    );
  }

  Future<int> deleteParticipant(int id) async {
    final db = await database;
    return await db.delete('participants', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteAllParticipants() async {
    final db = await database;
    return await db.delete('participants');
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }
}
