import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_set_model.dart';
import '../models/medication_model.dart';
import '../models/reference_chunk_model.dart';

class LocalDbService {
  static const String _orderSetsKey = 'edstat_order_sets_v4';
  static const String _medsKey = 'edstat_medications_v4';
  static const String _refsKey = 'edstat_reference_chunks_v4';
  static const String _pendingSyncKey = 'edstat_pending_sync';

  static const String _docNameKey = 'edstat_doctor_name';
  static const String _docLicenseKey = 'edstat_doctor_license';
  static const String _attendingEmKey = 'edstat_attending_em';

  static Future<Map<String, String>> getPhysicianProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'doctor_name': prefs.getString(_docNameKey) ?? 'FREOMEL RYAN E. JANUTO, MD',
      'license_no': prefs.getString(_docLicenseKey) ?? '145966',
      'attending_em': prefs.getString(_attendingEmKey) ?? '',
    };
  }

  static Future<void> savePhysicianProfile({
    required String doctorName,
    required String licenseNo,
    required String attendingEm,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_docNameKey, doctorName);
    await prefs.setString(_docLicenseKey, licenseNo);
    await prefs.setString(_attendingEmKey, attendingEm);
  }

  static Future<List<DoctorOrderSet>> getOrderSets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_orderSetsKey);
    if (raw == null) {
      final seedStr = await rootBundle.loadString('assets/seed/default_order_sets.json');
      final List decodedSeed = jsonDecode(seedStr);
      final sets = decodedSeed.map((e) => DoctorOrderSet.fromJson(e)).toList();
      await saveOrderSets(sets, markPending: false);
      return sets;
    }
    final List decoded = jsonDecode(raw);
    return decoded.map((e) => DoctorOrderSet.fromJson(e)).toList();
  }

  static Future<void> saveOrderSets(List<DoctorOrderSet> list, {bool markPending = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_orderSetsKey, jsonEncode(list.map((e) => e.toJson()).toList()));
    if (markPending) {
      await prefs.setBool(_pendingSyncKey, true);
    }
  }

  static Future<void> upsertOrderSet(DoctorOrderSet item) async {
    final list = await getOrderSets();
    final idx = list.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      list[idx] = item;
    } else {
      list.insert(0, item);
    }
    await saveOrderSets(list, markPending: true);
  }

  static Future<List<CustomMedication>> getMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_medsKey);
    if (raw == null) {
      final seedStr = await rootBundle.loadString('assets/seed/default_medications.json');
      final List decodedSeed = jsonDecode(seedStr);
      final meds = decodedSeed.map((e) => CustomMedication.fromJson(e)).toList();
      await saveMedications(meds, markPending: false);
      return meds;
    }
    final List decoded = jsonDecode(raw);
    return decoded.map((e) => CustomMedication.fromJson(e)).toList();
  }

  static Future<void> saveMedications(List<CustomMedication> list, {bool markPending = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_medsKey, jsonEncode(list.map((e) => e.toJson()).toList()));
    if (markPending) {
      await prefs.setBool(_pendingSyncKey, true);
    }
  }

  static Future<void> addMedication(CustomMedication med) async {
    final list = await getMedications();
    list.insert(0, med);
    await saveMedications(list, markPending: true);
  }

  static Future<List<ReferenceChunk>> getReferenceChunks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_refsKey);
    if (raw == null) return [];
    final List decoded = jsonDecode(raw);
    return decoded.map((e) => ReferenceChunk.fromJson(e)).toList();
  }

  static Future<void> addReferenceChunks(List<ReferenceChunk> newChunks) async {
    final existing = await getReferenceChunks();
    existing.addAll(newChunks);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_refsKey, jsonEncode(existing.map((e) => e.toJson()).toList()));
  }

  static Future<void> clearReferenceFile(String fileName) async {
    final existing = await getReferenceChunks();
    existing.removeWhere((e) => e.sourceFileName == fileName);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_refsKey, jsonEncode(existing.map((e) => e.toJson()).toList()));
  }

  static Future<String> exportFullBackupJson() async {
    final sets = await getOrderSets();
    final meds = await getMedications();
    final refs = await getReferenceChunks();
    return jsonEncode({
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'order_sets': sets.map((e) => e.toJson()).toList(),
      'medications': meds.map((e) => e.toJson()).toList(),
      'references': refs.map((e) => e.toJson()).toList(),
    });
  }
}
