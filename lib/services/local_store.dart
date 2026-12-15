import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/report.dart';

/// One line of the URP (reputation points) history.
class UrpEntry {
  final int delta;
  final String reason;
  final DateTime at;
  const UrpEntry(this.delta, this.reason, this.at);
}

/// A message received/sent through the offline (Nearby) mode.
class InboxMessage {
  final int id;
  final String kind; // MSG, SOS, REPORT
  final String sender;
  final String text;
  final DateTime at;
  final bool incoming;
  const InboxMessage({
    required this.id,
    required this.kind,
    required this.sender,
    required this.text,
    required this.at,
    required this.incoming,
  });
}

/// Local memory of the phone:
///  - SQLite (sqflite): URP history, cached reports, offline inbox
///  - SharedPreferences: small settings (voice alerts, shake)
/// Every method is safe: if the database could not open, it returns an empty result.
class LocalStore {
  LocalStore._();
  static final LocalStore instance = LocalStore._();

  Database? _db;
  SharedPreferences? _prefs;

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('SharedPreferences failed: $e');
    }
    try {
      final path = p.join(await getDatabasesPath(), 'foundly_local.db');
      _db = await openDatabase(
        path,
        version: 1,
        onCreate: (db, v) async {
          await db.execute('CREATE TABLE urp_log('
              'id INTEGER PRIMARY KEY AUTOINCREMENT, uid TEXT NOT NULL, '
              'delta INTEGER NOT NULL, reason TEXT NOT NULL, created_at INTEGER NOT NULL)');
          await db.execute('CREATE TABLE report_cache('
              'id TEXT PRIMARY KEY, json TEXT NOT NULL, cached_at INTEGER NOT NULL)');
          await db.execute('CREATE TABLE offline_inbox('
              'id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, sender TEXT NOT NULL, '
              'text TEXT NOT NULL, incoming INTEGER NOT NULL, created_at INTEGER NOT NULL)');
        },
      );
    } catch (e) {
      debugPrint('SQLite failed: $e');
    }
  }

  // ---------------- Settings (SharedPreferences) ----------------

  bool get ttsEnabled => _prefs?.getBool('tts_enabled') ?? true;
  Future<void> setTtsEnabled(bool v) async => _prefs?.setBool('tts_enabled', v);

  bool get shakeEnabled => _prefs?.getBool('shake_enabled') ?? true;
  Future<void> setShakeEnabled(bool v) async => _prefs?.setBool('shake_enabled', v);

  /// 'en' or 'id'. Null means use device locale.
  String? get appLocale => _prefs?.getString('app_locale');
  Future<void> setAppLocale(String v) async => _prefs?.setString('app_locale', v);

  // ---------------- URP log ----------------

  Future<void> addUrp(String uid, int delta, String reason) async {
    await _db?.insert('urp_log', {
      'uid': uid,
      'delta': delta,
      'reason': reason,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<int> urpTotal(String uid) async {
    final db = _db;
    if (db == null) return 0;
    final r = await db.rawQuery(
        'SELECT COALESCE(SUM(delta),0) AS t FROM urp_log WHERE uid = ?', [uid]);
    return (r.first['t'] as num?)?.toInt() ?? 0;
  }

  Future<List<UrpEntry>> urpHistory(String uid, {int limit = 8}) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await db.query('urp_log',
        where: 'uid = ?', whereArgs: [uid], orderBy: 'id DESC', limit: limit);
    return rows
        .map((m) => UrpEntry(
              (m['delta'] as num).toInt(),
              m['reason'] as String,
              DateTime.fromMillisecondsSinceEpoch((m['created_at'] as num).toInt()),
            ))
        .toList();
  }

  // ---------------- Report cache ----------------

  Future<void> cacheReports(List<Report> list) async {
    final db = _db;
    if (db == null) return;
    final batch = db.batch();
    batch.delete('report_cache');
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final r in list.take(100)) {
      batch.insert('report_cache', {
        'id': r.id,
        'json': jsonEncode(r.toJson()),
        'cached_at': now,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<Report>> cachedReports() async {
    final db = _db;
    if (db == null) return const [];
    final rows = await db.query('report_cache');
    final out = <Report>[];
    for (final m in rows) {
      try {
        out.add(Report.fromJson(jsonDecode(m['json'] as String) as Map<String, dynamic>));
      } catch (_) {}
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  // ---------------- Offline inbox ----------------

  Future<void> addInbox(String kind, String sender, String text, {required bool incoming}) async {
    await _db?.insert('offline_inbox', {
      'kind': kind,
      'sender': sender,
      'text': text,
      'incoming': incoming ? 1 : 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<InboxMessage>> inbox({int limit = 50}) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await db.query('offline_inbox', orderBy: 'id DESC', limit: limit);
    return rows
        .map((m) => InboxMessage(
              id: (m['id'] as num).toInt(),
              kind: m['kind'] as String,
              sender: m['sender'] as String,
              text: m['text'] as String,
              at: DateTime.fromMillisecondsSinceEpoch((m['created_at'] as num).toInt()),
              incoming: (m['incoming'] as num) == 1,
            ))
        .toList();
  }
}
