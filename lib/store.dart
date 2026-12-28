import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'notifications.dart';

final store = Store();

String newId() => DateTime.now().microsecondsSinceEpoch.toString();

/// Copies a picked file into the app's own folder so it is not lost later.
Future<String> keepFile(String sourcePath, String name) async {
  final dir = await getApplicationDocumentsDirectory();
  final target = '${dir.path}/${newId()}_$name';
  await File(sourcePath).copy(target);
  return target;
}

/// All app data, saved on the device as JSON.
class Store extends ChangeNotifier {
  static const _key = 'insureride_data';

  final List<Vehicle> vehicles = [];
  final List<Policy> policies = [];
  final List<Claim> claims = [];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    vehicles.addAll((j['vehicles'] as List).map((e) => Vehicle.fromJson(e)));
    policies.addAll((j['policies'] as List).map((e) => Policy.fromJson(e)));
    claims.addAll((j['claims'] as List).map((e) => Claim.fromJson(e)));
    await _syncReminders();
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'vehicles': vehicles.map((e) => e.toJson()).toList(),
        'policies': policies.map((e) => e.toJson()).toList(),
        'claims': claims.map((e) => e.toJson()).toList(),
      }),
    );
  }

  Vehicle vehicle(String id) => vehicles.firstWhere((v) => v.id == id);

  /// The policy that runs the longest for a vehicle, or null if it has none.
  Policy? latestPolicy(String vehicleId) {
    Policy? latest;
    for (final p in policies.where((p) => p.vehicleId == vehicleId)) {
      if (latest == null || p.end.isAfter(latest.end)) latest = p;
    }
    return latest;
  }

  Future<void> saveVehicle(Vehicle v) async {
    final i = vehicles.indexWhere((e) => e.id == v.id);
    i < 0 ? vehicles.add(v) : vehicles[i] = v;
    await _save();
    await _syncReminders();
  }

  Future<void> deleteVehicle(String id) async {
    vehicles.removeWhere((v) => v.id == id);
    policies.removeWhere((p) => p.vehicleId == id);
    claims.removeWhere((c) => c.vehicleId == id);
    await _save();
    await _syncReminders();
  }

  Future<void> addPolicy(Policy p) async {
    policies.add(p);
    await _save();
    await _syncReminders();
  }

  Future<void> deletePolicy(String id) async {
    policies.removeWhere((p) => p.id == id);
    await _save();
    await _syncReminders();
  }

  Future<void> addDocument(Policy p, PolicyDocument d) async {
    p.documents.add(d);
    await _save();
  }

  Future<void> removeDocument(Policy p, PolicyDocument d) async {
    p.documents.remove(d);
    await _save();
  }

  Future<void> addClaim(Claim c) async {
    c.history.add('${formatDate(today())}: Submitted');
    claims.insert(0, c);
    await _save();
  }

  /// Demo only: stands in for an update from the insurer.
  Future<void> updateClaim(Claim c, {bool reject = false}) async {
    if (c.closed) return;
    reject ? c.rejected = true : c.stage++;
    c.history.add('${formatDate(today())}: ${c.status}');
    await _save();
  }

  Future<void> _syncReminders() async {
    final current = <(Policy, Vehicle)>[];
    for (final v in vehicles) {
      final p = latestPolicy(v.id);
      if (p != null) current.add((p, v));
    }
    await Reminders.reschedule(current);
  }
}
