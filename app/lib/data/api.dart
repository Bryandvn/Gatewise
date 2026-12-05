import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/env.dart';
import 'models.dart';

SupabaseClient get db => Supabase.instance.client;

/// Calls the server functions in the web project's /api folder (hosted on Vercel).
/// They hold the Paystack, VTpass and Supabase service keys, so the phone never sees them.
class Api {
  static Uri _u(String path) => Uri.parse('${Env.apiBase}/api/$path');

  static Future<ServerConfig> config() async {
    try {
      final r = await http.get(_u('config')).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return ServerConfig.fromJson(jsonDecode(r.body));
    } catch (_) {
      /* offline or not deployed: keep defaults */
    }
    return const ServerConfig();
  }

  static Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async {
    final token = db.auth.currentSession?.accessToken;
    final r = await http
        .post(_u(path), headers: {'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'}, body: jsonEncode(body ?? {}))
        .timeout(const Duration(seconds: 45));
    Map<String, dynamic> j = {};
    try {
      j = jsonDecode(r.body) as Map<String, dynamic>;
    } catch (_) {}
    if (r.statusCode >= 400) throw AppError(j['error'] as String? ?? 'Server error (${r.statusCode})');
    return j;
  }
}

class AppError implements Exception {
  final String message;
  AppError(this.message);
  @override
  String toString() => message;
}

/// True when the error looks like "no network", so the guard app can fall back to offline checks.
bool isNetworkError(Object e) {
  if (e is SocketException || e is TimeoutException || e is http.ClientException) return true;
  final s = e.toString();
  return s.contains('SocketException') ||
      s.contains('Failed host lookup') ||
      s.contains('ClientException') ||
      s.contains('Connection refused') ||
      s.contains('Network is unreachable');
}

/// A short message a person can read.
String friendly(Object e) {
  if (isNetworkError(e)) return 'No network. Check your connection and try again.';
  if (e is PostgrestException) return e.message;
  if (e is AuthException) return e.message;
  if (e is AppError) return e.message;
  return e.toString().replaceFirst('Exception: ', '');
}

Map<String, dynamic> asMap(dynamic v) => Map<String, dynamic>.from(v as Map);
List<Map<String, dynamic>> asList(dynamic v) => (v as List).map(asMap).toList();
