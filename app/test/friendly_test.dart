import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatewise/data/api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('auth errors show the real message', () {
    final e = AuthApiException('Unsupported phone provider', statusCode: '400');
    expect(friendly(e), 'Unsupported phone provider');
  });

  test('connection failures say so and include the cause', () {
    final m = friendly(const SocketException("Failed host lookup: 'your-project.supabase.co'"));
    expect(m, startsWith("Couldn't reach the server"));
    expect(m, contains('Failed host lookup'));
  });

  test('supabase fetch failures are treated as connection errors with detail', () {
    final m = friendly(AuthRetryableFetchException(message: 'ClientException: Failed to fetch'));
    expect(m, startsWith("Couldn't reach the server"));
    expect(m, contains('Failed to fetch'));
  });

  test('app and database errors pass through', () {
    expect(friendly(AppError('Fill in every field')), 'Fill in every field');
    expect(friendly(const PostgrestException(message: 'Estate code not recognised')), 'Estate code not recognised');
  });
}
