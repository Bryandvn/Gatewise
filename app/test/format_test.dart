import 'package:flutter_test/flutter_test.dart';
import 'package:gatewise/core/format.dart';

void main() {
  test('phone numbers are normalised to +234', () {
    expect(toE164('0803 555 0142'), '+2348035550142');
    expect(toE164('8035550142'), '+2348035550142');
    expect(toE164('+234 803 555 0142'), '+2348035550142');
    expect(toE164('12345'), isNull);
  });

  test('naira formatting', () {
    expect(naira(75000), '₦75,000');
    expect(naira(null), '₦0');
  });

  test('power quote matches the database tariff', () {
    final q = powerQuote(10000);
    expect(q.units.toStringAsFixed(1), '44.0');
  });
}
