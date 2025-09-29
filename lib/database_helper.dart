import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static const _databaseName = "Requisites.db";
  static const _databaseVersion = 1;

  static const table = 'requisites';

  static const columnId = 'id';
  static const columnFrom = 'app_from';
  static const columnToken = 'token';
  static const columnNumber = 'number';
  static const columnUrl = 'url';

  // делаем этот класс синглтоном
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // открывает базу данных и создает ее, если она не существует
  _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(path,
        version: _databaseVersion,
        onCreate: _onCreate);
  }

  // Создание таблицы в SQL
  Future _onCreate(Database db, int version) async {
    await db.execute('''
          CREATE TABLE $table (
            $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
            $columnFrom TEXT NOT NULL,
            $columnToken TEXT NOT NULL,
            $columnNumber TEXT NOT NULL,
            $columnUrl TEXT NOT NULL
          )
          ''');
  }

  // Метод для вставки данных
  Future<int> insert(Map<String, dynamic> row) async {
    Database db = await instance.database;
    return await db.insert(table, row);
  }

  // Метод для получения всех данных
  Future<List<Map<String, dynamic>>> queryAllRows() async {
    Database db = await instance.database;
    return await db.query(table);
  }
  
  // Метод для удаления
  Future<int> delete(int id) async {
    Database db = await instance.database;
    return await db.delete(
      table,
      where: '$columnId = ?', // Условие для поиска нужной строки
      whereArgs: [id],      // Аргумент для условия
    );
  }

  // === НОВЫЙ МЕТОД ДЛЯ ПОИСКА ПО ИМЕНИ ПАКЕТА ===
  /// Ищет одну запись по значению в колонке 'app_from'.
  /// Возвращает карту с данными, если найдено, или null, если нет.
  Future<Map<String, dynamic>?> queryByFrom(String from) async {
    Database db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      table,
      where: '$columnFrom = ?', // Ищем по колонке app_from
      whereArgs: [from],
      limit: 1, // Нам нужна только первая найденная запись
    );
    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }
}