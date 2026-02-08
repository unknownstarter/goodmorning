import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/app_models.dart';

class UserProfileService {
  static final UserProfileService _instance = UserProfileService._();
  factory UserProfileService() => _instance;
  UserProfileService._();

  static const _profileKey = 'user_profile_json';
  Database? _db;

  /// SQLite DB 초기화
  Future<void> init() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      '$dbPath/goodmorning_logs.db',
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE behavior_logs (
            sessionId TEXT PRIMARY KEY,
            timestamp TEXT NOT NULL,
            totalDurationSec INTEGER NOT NULL,
            sectionsHeard TEXT NOT NULL,
            sectionsSkipped TEXT NOT NULL,
            userResponse TEXT,
            callCompleted INTEGER NOT NULL,
            dayOfWeek INTEGER NOT NULL,
            alarmTime TEXT NOT NULL
          )
        ''');
      },
    );
  }

  /// 프로파일 가져오기
  Future<UserProfile> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_profileKey);
    if (json == null) return UserProfile.defaultProfile();
    try {
      return UserProfile.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } catch (_) {
      return UserProfile.defaultProfile();
    }
  }

  /// 프로파일 저장
  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  /// 기본 프로파일 생성 또는 가져오기
  Future<UserProfile> getOrCreateDefault(VoiceGender gender) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_profileKey);
    if (json != null) {
      try {
        return UserProfile.fromJson(jsonDecode(json) as Map<String, dynamic>);
      } catch (_) {
        // 파싱 실패 시 새로 생성
      }
    }
    final profile = UserProfile.defaultProfile(voiceGender: gender.name);
    await saveProfile(profile);
    return profile;
  }

  /// 행동 로그 기록
  Future<void> logBehavior(BehaviorLog log) async {
    await init();
    await _db!.insert(
      'behavior_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 최근 로그 조회
  Future<List<BehaviorLog>> getRecentLogs(int count) async {
    await init();
    final maps = await _db!.query(
      'behavior_logs',
      orderBy: 'timestamp DESC',
      limit: count,
    );
    return maps.map((m) => BehaviorLog.fromMap(m)).toList();
  }

  /// 전체 세션 수
  Future<int> getSessionCount() async {
    await init();
    final result = await _db!.rawQuery('SELECT COUNT(*) as cnt FROM behavior_logs');
    return result.first['cnt'] as int;
  }
}
