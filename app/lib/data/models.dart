// Plain data classes that mirror the tables in supabase/schema.sql.

DateTime _dt(dynamic v) => DateTime.parse(v as String);
DateTime? _dtn(dynamic v) => v == null ? null : DateTime.parse(v as String);
double _num(dynamic v) => v == null ? 0 : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0);

class Profile {
  final String id, fullName, role, first, last, address, country;
  final String? phone, email, avatarUrl, estateId, houseId;
  Profile.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      fullName = (j['full_name'] ?? '') as String,
      first = (j['first_name'] ?? '') as String,
      last = (j['last_name'] ?? '') as String,
      address = (j['address'] ?? '') as String,
      country = (j['country'] ?? 'Nigeria') as String,
      role = (j['role'] ?? 'resident') as String,
      phone = j['phone'],
      email = j['email'],
      avatarUrl = j['avatar_url'],
      estateId = j['estate_id'],
      houseId = j['house_id'];

  bool get isStaff => role == 'guard' || role == 'manager';
  String get firstName {
    if (first.trim().isNotEmpty) return first.trim();
    final f = fullName.trim().split(RegExp(r'\s+')).first;
    return f.isEmpty ? 'there' : f;
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final s = parts.take(2).map((w) => w[0]).join().toUpperCase();
    return s.isEmpty ? 'G' : s;
  }
}

class Estate {
  final String id, name, joinCode;
  final double levyAmount;
  Estate.fromJson(Map<String, dynamic> j) : id = j['id'], name = j['name'], joinCode = j['join_code'], levyAmount = _num(j['levy_amount']);
  String get shortName => name.split(',').first;
}

class House {
  final String id, number;
  double levyOwed;
  bool blocked;
  House.fromJson(Map<String, dynamic> j) : id = j['id'], number = j['number'], levyOwed = _num(j['levy_owed']), blocked = j['blocked'] == true;
}

enum PassState { active, used, expired, revoked }

class Pass {
  final String id, code, visitorName, kind;
  final DateTime validUntil;
  final DateTime? usedAt;
  final bool revoked;
  Pass.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      code = j['code'],
      visitorName = j['visitor_name'],
      kind = j['kind'],
      validUntil = _dt(j['valid_until']),
      usedAt = _dtn(j['used_at']),
      revoked = j['revoked'] == true;

  bool get once => kind == 'once';
  PassState get state => revoked
      ? PassState.revoked
      : (once && usedAt != null)
      ? PassState.used
      : DateTime.now().isAfter(validUntil)
      ? PassState.expired
      : PassState.active;
}

class WalletTx {
  final String id, kind, status, description;
  final double amount;
  final DateTime createdAt;
  WalletTx.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      kind = j['kind'],
      status = j['status'],
      description = (j['description'] ?? '') as String,
      amount = _num(j['amount']),
      createdAt = _dt(j['created_at']);
  String get title => kind == 'topup'
      ? 'Wallet top-up'
      : kind == 'levy'
      ? 'Service charge'
      : 'Power token';
}

class Meter {
  final String id, label, meterNumber, disco;
  Meter.fromJson(Map<String, dynamic> j) : id = j['id'], label = j['label'], meterNumber = j['meter_number'], disco = j['disco'];
}

class PowerPurchase {
  final String? meterId;
  final String token;
  final double amount, units;
  final bool simulated;
  final DateTime createdAt;
  PowerPurchase.fromJson(Map<String, dynamic> j)
    : meterId = j['meter_id'],
      token = j['token'],
      amount = _num(j['amount']),
      units = _num(j['units']),
      simulated = j['simulated'] != false,
      createdAt = _dt(j['created_at']);
}

class GateEvent {
  final String? id, houseId, houseNumber;
  final String visitorName, direction, gate;
  final bool offline;
  final DateTime createdAt;
  GateEvent.fromJson(Map<String, dynamic> j, {String? houseNumber})
    : id = j['id'],
      houseId = j['house_id'],
      houseNumber = houseNumber ?? (j['houses'] is Map ? j['houses']['number'] : null),
      visitorName = j['visitor_name'],
      direction = j['direction'],
      gate = (j['gate'] ?? 'Main gate') as String,
      offline = j['offline'] == true,
      createdAt = _dt(j['created_at']);
  GateEvent.local({required this.visitorName, required this.direction, required this.houseNumber, required this.offline})
    : id = null,
      houseId = null,
      gate = 'Main gate',
      createdAt = DateTime.now();
  bool get isIn => direction == 'in';
}

/// Result of a guard checking a code (from verify_pass, or from the saved offline list).
class CheckResult {
  final String status; // valid | used | expired | revoked | invalid
  final String? passId, visitorName, houseNumber, hostName, kind;
  final DateTime? validUntil, usedAt;
  final bool offline;
  CheckResult({
    required this.status,
    this.passId,
    this.visitorName,
    this.houseNumber,
    this.hostName,
    this.kind,
    this.validUntil,
    this.usedAt,
    this.offline = false,
  });
  factory CheckResult.fromJson(Map<String, dynamic> j, {bool offline = false, String? status}) => CheckResult(
    status: status ?? (j['status'] ?? 'invalid'),
    passId: j['pass_id'],
    visitorName: j['visitor_name'],
    houseNumber: j['house_number'],
    hostName: j['host_name'],
    kind: j['kind'],
    validUntil: _dtn(j['valid_until']),
    usedAt: _dtn(j['used_at']),
    offline: offline,
  );
  bool get valid => status == 'valid';
}

class PowerDay {
  final DateTime day;
  final double total;
  final int purchases;
  PowerDay.fromJson(Map<String, dynamic> j) : day = DateTime.parse(j['day']), total = _num(j['total']), purchases = (j['purchases'] as num?)?.toInt() ?? 0;
}

class ServerConfig {
  final bool paystack, testTopup, vtpass;
  const ServerConfig({this.paystack = false, this.testTopup = false, this.vtpass = false});
  ServerConfig.fromJson(Map<String, dynamic> j) : paystack = j['paystack'] == true, testTopup = j['testTopup'] == true, vtpass = j['vtpass'] == true;
}
