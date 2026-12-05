import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models.dart';

/// Today's active passes saved on the guard's phone, plus entries made while offline.
class OfflineStore {
  static const _listKey = 'gw_offline', _queueKey = 'gw_queue';

  static Future<List<Map<String, dynamic>>> passes() async {
    final s = (await SharedPreferences.getInstance()).getString(_listKey);
    return s == null ? [] : (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<void> savePasses(List<Map<String, dynamic>> list) async => (await SharedPreferences.getInstance()).setString(_listKey, jsonEncode(list));

  static Future<List<Map<String, dynamic>>> queue() async {
    final s = (await SharedPreferences.getInstance()).getString(_queueKey);
    return s == null ? [] : (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<void> saveQueue(List<Map<String, dynamic>> q) async => (await SharedPreferences.getInstance()).setString(_queueKey, jsonEncode(q));

  static Future<void> enqueue(String passId, String dir, DateTime at) async => saveQueue([
    ...await queue(),
    {'pass_id': passId, 'dir': dir, 'at': at.toUtc().toIso8601String()},
  ]);

  static Future<void> markUsed(String passId, DateTime at) async {
    final list = await passes();
    for (final p in list) {
      if (p['pass_id'] == passId) p['used_at'] ??= at.toUtc().toIso8601String();
    }
    await savePasses(list);
  }

  /// Checks a code against the saved list, the same rules as verify_pass in the database.
  static Future<CheckResult> check(String code) async {
    final p = (await passes()).where((x) => x['code'] == code).firstOrNull;
    if (p == null) return CheckResult(status: 'invalid', offline: true);
    final usedQ = (await queue()).where((q) => q['pass_id'] == p['pass_id'] && q['dir'] == 'in').firstOrNull;
    final usedAt = p['used_at'] ?? usedQ?['at'];
    final validUntil = DateTime.parse(p['valid_until'] as String);
    final status = p['kind'] == 'once' && usedAt != null
        ? 'used'
        : DateTime.now().isAfter(validUntil)
        ? 'expired'
        : 'valid';
    return CheckResult.fromJson({...p, 'used_at': usedAt}, offline: true, status: status);
  }
}
