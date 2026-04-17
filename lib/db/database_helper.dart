import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/timetable_slot.dart';
import '../models/attendance_record.dart';
import '../models/semester.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _db;

  DatabaseHelper._internal();

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'attendance_v4.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onOpen: (db) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS semesters (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            startDate TEXT,
            endDate TEXT,
            isActive INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS timetable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            semesterId INTEGER,
            subject TEXT,
            day TEXT,
            startTime TEXT,
            endTime TEXT,
            isTemp INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS attendance (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            semesterId INTEGER,
            slotId INTEGER,
            subject TEXT,
            status TEXT,
            date TEXT,
            time TEXT
          )
        ''');
      },
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS semesters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        startDate TEXT,
        endDate TEXT,
        isActive INTEGER DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS timetable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semesterId INTEGER,
        subject TEXT,
        day TEXT,
        startTime TEXT,
        endTime TEXT,
        isTemp INTEGER DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semesterId INTEGER,
        slotId INTEGER,
        subject TEXT,
        status TEXT,
        date TEXT,
        time TEXT
      )
    ''');
  }

  // ─── Semester ───────────────────────────────────────────

  Future<int> insertSemester(Semester semester) async {
    final d = await db;
    return d.insert('semesters', semester.toMap());
  }

  Future<List<Semester>> getAllSemesters() async {
    final d = await db;
    final maps =
        await d.query('semesters', orderBy: 'id DESC');
    return maps.map((m) => Semester.fromMap(m)).toList();
  }

  Future<Semester?> getActiveSemester() async {
    final d = await db;
    final maps = await d.query('semesters',
        where: 'isActive = ?', whereArgs: [1], limit: 1);
    if (maps.isEmpty) return null;
    return Semester.fromMap(maps.first);
  }

  Future<void> setActiveSemester(int semesterId) async {
    final d = await db;
    // deactivate all
    await d.update('semesters', {'isActive': 0});
    // activate selected
    await d.update('semesters', {'isActive': 1},
        where: 'id = ?', whereArgs: [semesterId]);
  }

  Future<int> updateSemester(Semester semester) async {
    final d = await db;
    return d.update('semesters', semester.toMap(),
        where: 'id = ?', whereArgs: [semester.id]);
  }

  Future<int> deleteSemester(int id) async {
    final d = await db;
    // also delete timetable and attendance for this semester
    await d.delete('timetable',
        where: 'semesterId = ?', whereArgs: [id]);
    await d.delete('attendance',
        where: 'semesterId = ?', whereArgs: [id]);
    return d.delete('semesters', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Timetable ─────────────────────────────────────────

  Future<int> insertSlot(TimetableSlot slot) async {
    final d = await db;
    return d.insert('timetable', slot.toMap());
  }

  Future<List<TimetableSlot>> getAllSlots(int semesterId) async {
    final d = await db;
    final maps = await d.query('timetable',
        where: 'semesterId = ?',
        whereArgs: [semesterId],
        orderBy: 'startTime ASC');
    return maps.map((m) => TimetableSlot.fromMap(m)).toList();
  }

  Future<List<TimetableSlot>> getSlotsByDay(
      String day, int semesterId) async {
    final d = await db;
    final maps = await d.query('timetable',
        where: 'day = ? AND semesterId = ?',
        whereArgs: [day, semesterId],
        orderBy: 'startTime ASC');
    return maps.map((m) => TimetableSlot.fromMap(m)).toList();
  }

  Future<int> deleteSlot(int id) async {
    final d = await db;
    return d.delete('timetable', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateSlot(TimetableSlot slot) async {
    final d = await db;
    return d.update('timetable', slot.toMap(),
        where: 'id = ?', whereArgs: [slot.id]);
  }

  // ─── Attendance ─────────────────────────────────────────

  Future<int> insertAttendance(AttendanceRecord record) async {
    final d = await db;
    return d.insert('attendance', record.toMap());
  }

  Future<List<AttendanceRecord>> getAttendanceBySubject(
      String subject, int semesterId) async {
    final d = await db;
    final maps = await d.query('attendance',
        where: 'subject = ? AND semesterId = ?',
        whereArgs: [subject, semesterId]);
    return maps.map((m) => AttendanceRecord.fromMap(m)).toList();
  }

  Future<List<AttendanceRecord>> getAttendanceByDate(
      String date, int semesterId) async {
    final d = await db;
    final maps = await d.query('attendance',
        where: 'date = ? AND semesterId = ?',
        whereArgs: [date, semesterId]);
    return maps.map((m) => AttendanceRecord.fromMap(m)).toList();
  }

  Future<List<AttendanceRecord>> getAllAttendance(
      int semesterId) async {
    final d = await db;
    final maps = await d.query('attendance',
        where: 'semesterId = ?', whereArgs: [semesterId]);
    return maps.map((m) => AttendanceRecord.fromMap(m)).toList();
  }

  Future<List<String>> getAllSubjects(int semesterId) async {
    final d = await db;
    final maps = await d.rawQuery(
        'SELECT DISTINCT subject FROM timetable WHERE semesterId = ?',
        [semesterId]);
    return maps.map((m) => m['subject'] as String).toList();
  }

  Future<int> deleteAttendance(int id) async {
    final d = await db;
    return d.delete('attendance', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateAttendanceStatus(int id, String newStatus) async {
    final d = await db;
    return d.update('attendance', {'status': newStatus},
        where: 'id = ?', whereArgs: [id]);
  }
}