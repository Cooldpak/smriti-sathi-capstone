import 'dart:async';
import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class PatientProfile {
  const PatientProfile({required this.id, required this.name, required this.language});
  final int id;
  final String name;
  final String language;
  factory PatientProfile.fromJson(Map<String, dynamic> json) => PatientProfile(id: json['id'] as int, name: json['name'] as String, language: json['language'] as String? ?? 'en');
}

class PatientRepository {
  PatientRepository({String? apiUrl}) : _dio = Dio(BaseOptions(baseUrl: apiUrl ?? const String.fromEnvironment('SMRITI_API_URL', defaultValue: 'http://10.0.2.2:8000'), connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 12)));
  final Dio _dio;
  final _secure = const FlutterSecureStorage();
  Database? _database;
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  static const _uuid = Uuid();

  Future<Database> get database async {
    if (_database != null) return _database!;
    final root = await getDatabasesPath();
    _database = await openDatabase(p.join(root, 'smriti_sathi.db'), version: 2, onCreate: (db, _) async {
      await db.execute('CREATE TABLE pending_sessions (client_id TEXT PRIMARY KEY, patient_id INTEGER NOT NULL, game TEXT NOT NULL, accuracy REAL NOT NULL, response_time REAL NOT NULL, error_rate REAL NOT NULL, level INTEGER NOT NULL, created_at TEXT NOT NULL)');
      await db.execute('CREATE TABLE game_levels (patient_id INTEGER NOT NULL, game TEXT NOT NULL, level INTEGER NOT NULL, PRIMARY KEY(patient_id, game))');
      await db.execute('CREATE TABLE activity_history (id INTEGER PRIMARY KEY AUTOINCREMENT, patient_id INTEGER NOT NULL, game TEXT NOT NULL, score REAL NOT NULL, created_at TEXT NOT NULL)');
    }, onUpgrade: (db, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        await db.execute('CREATE TABLE game_levels (patient_id INTEGER NOT NULL, game TEXT NOT NULL, level INTEGER NOT NULL, PRIMARY KEY(patient_id, game))');
        await db.execute('CREATE TABLE activity_history (id INTEGER PRIMARY KEY AUTOINCREMENT, patient_id INTEGER NOT NULL, game TEXT NOT NULL, score REAL NOT NULL, created_at TEXT NOT NULL)');
      }
    });
    return _database!;
  }

  Future<void> _setToken(String token) async {
    await _secure.write(key: 'access_token', value: token);
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }
  Future<bool> get hasToken async => (await _secure.read(key: 'access_token')) != null;
  Future<void> restoreToken() async { final token = await _secure.read(key: 'access_token'); if (token != null) _dio.options.headers['Authorization'] = 'Bearer $token'; }
  Future<void> signOut() async { await _connectivity?.cancel(); _connectivity = null; await _secure.delete(key: 'access_token'); _dio.options.headers.remove('Authorization'); }

  Future<PatientProfile> signIn(String email, String password) async {
    final response = await _dio.post('/auth/login', data: {'email': email, 'password': password});
    if (response.data['role'] != 'patient') throw const FormatException('This login is for a patient account.');
    await _setToken(response.data['access_token'] as String);
    return PatientProfile.fromJson((await _dio.get('/my/patient')).data as Map<String, dynamic>);
  }

  Future<PatientProfile> claimAccount({required String code, required String email, required String name, required String password}) async {
    final response = await _dio.post('/patients/claim', data: {'code': code, 'email': email, 'name': name, 'password': password});
    await _setToken(response.data['access_token'] as String);
    return PatientProfile.fromJson((await _dio.get('/my/patient')).data as Map<String, dynamic>);
  }

  Future<PatientProfile> loadProfile() async => PatientProfile.fromJson((await _dio.get('/my/patient')).data as Map<String, dynamic>);

  Future<int> levelFor(int patientId, String game) async {
    final db = await database;
    final rows = await db.query('game_levels', where: 'patient_id = ? AND game = ?', whereArgs: [patientId, game], limit: 1);
    return rows.isEmpty ? 1 : rows.first['level'] as int;
  }

  Future<void> recordSession({required int patientId, required String game, required double accuracy, required double responseTime, required double errorRate, required int level}) async {
    final db = await database;
    final clientId = _uuid.v4();
    final selectedLevel = level;
    final a = accuracy.clamp(0, 1).toDouble(), t = responseTime.clamp(0, 1).toDouble(), e = errorRate.clamp(0, 1).toDouble();
    final score = .5 * a + .3 * (1 - t) + .2 * (1 - e);
    final history = await db.query('activity_history', columns: ['score'], where: 'patient_id = ? AND game = ?', whereArgs: [patientId, game], orderBy: 'id DESC', limit: 1);
    final previous = history.isEmpty ? null : (history.first['score'] as num).toDouble();
    final next = score >= .8 && previous != null && previous >= .8 ? min(10, selectedLevel + 1).toInt() : score < .5 ? max(1, selectedLevel - 1).toInt() : selectedLevel;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.insert('pending_sessions', {'client_id': clientId, 'patient_id': patientId, 'game': game, 'accuracy': a, 'response_time': t, 'error_rate': e, 'level': selectedLevel, 'created_at': now});
    await db.insert('activity_history', {'patient_id': patientId, 'game': game, 'score': score, 'created_at': now});
    await db.insert('game_levels', {'patient_id': patientId, 'game': game, 'level': next}, conflictAlgorithm: ConflictAlgorithm.replace);
    await syncPending(patientId: patientId);
  }

  Future<int> syncPending({required int patientId}) async {
    final db = await database;
    var synced = 0;
    final pending = await db.query('pending_sessions', where: 'patient_id = ?', whereArgs: [patientId], orderBy: 'created_at');
    for (final row in pending) {
      try {
        final id = row['client_id'] as String;
        final response = await _dio.post('/patients/${row['patient_id']}/sessions', data: {'client_id': id, 'game': row['game'], 'accuracy': row['accuracy'], 'response_time': row['response_time'], 'error_rate': row['error_rate'], 'level': row['level']});
        final next = response.data['next_level'] as int?;
        if (next != null) await db.insert('game_levels', {'patient_id': row['patient_id'], 'game': row['game'], 'level': next}, conflictAlgorithm: ConflictAlgorithm.replace);
        await db.delete('pending_sessions', where: 'client_id = ?', whereArgs: [id]);
        synced++;
      } on DioException catch (e) {
        if (e.response != null) rethrow;
        break;
      }
    }
    return synced;
  }

  Future<List<Map<String, dynamic>>> reminders(int patientId) async => (await _dio.get('/patients/$patientId/reminders')).data.cast<Map<String, dynamic>>();
  Future<void> completeReminder(int id) async { await _dio.patch('/reminders/$id/complete'); }

  void watchConnectivity({required int patientId}) {
    _connectivity?.cancel();
    _connectivity = Connectivity().onConnectivityChanged.listen((states) {
      if (states.any((s) => s != ConnectivityResult.none)) syncPending(patientId: patientId).ignore();
    });
  }
  Future<void> dispose() async { await _connectivity?.cancel(); await _database?.close(); }
}
