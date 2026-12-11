import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../models/order_set_model.dart';
import '../models/reference_chunk_model.dart';
import 'local_db_service.dart';

class ReferenceRagService {
  /// Ingests Markdown (.md) or Plain Text (.txt) exported from Gemini Notes / NotebookLM
  static Future<int> ingestLocalTextFile(File file) async {
    final fileName = file.uri.pathSegments.last;
    final chunks = <ReferenceChunk>[];
    const uuid = Uuid();

    final rawText = await file.readAsString();
    final sections = rawText.split(RegExp(r'\n(?=##+ )'));
    for (int i = 0; i < sections.length; i++) {
      final sec = sections[i].trim();
      if (sec.isNotEmpty) {
        chunks.add(ReferenceChunk(
          id: uuid.v4(),
          sourceFileName: fileName,
          pageOrSection: i + 1,
          content: sec,
        ));
      }
    }

    await LocalDbService.addReferenceChunks(chunks);
    return chunks.length;
  }

  static Future<List<ReferenceChunk>> searchRelevantChunks(String diagnosis) async {
    final all = await LocalDbService.getReferenceChunks();
    if (all.isEmpty) return [];

    final keywords = diagnosis
        .toLowerCase()
        .split(RegExp(r'\W+'))
        .where((w) => w.length > 2)
        .toSet();

    final scored = <MapEntry<ReferenceChunk, int>>[];
    for (final chunk in all) {
      final lower = chunk.content.toLowerCase();
      int score = 0;
      for (final kw in keywords) {
        if (lower.contains(kw)) score += 3;
      }
      if (score > 0) scored.add(MapEntry(chunk, score));
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.take(6).map((e) => e.key).toList();
  }

  static Future<DoctorOrderSet> generateGroundedOrderFromDiagnosis({
    required String geminiApiKey,
    required String diagnosis,
    required List<ReferenceChunk> retrievedChunks,
  }) async {
    if (retrievedChunks.isEmpty || geminiApiKey.trim().isEmpty) {
      return DoctorOrderSet(
        id: const Uuid().v4(),
        title: diagnosis,
        category: 'Emergency',
        isEmergency: true,
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        primarySurvey: {
          'airway': 'Patent, self-maintained',
          'breathing': 'RR ___ cpm, SpO2 ___%',
          'circulation': 'HR ___ bpm, BP ___/___ mmHg',
          'disability': 'GCS 15 (E4V5M6) | Pupils: 2-3mm EBRTL | RBS/CBG: ___ mg/dL',
          'exposure': 'No acute trauma noted',
        },
        secondarySurvey: {
          'symptoms': 'No matching reference files found in Vault for "$diagnosis". Upload Gemini Notes (.md/.txt) first.',
          'allergies': 'NKDA',
          'medications': '',
          'past_history': '',
          'last_meal': '',
          'events': '',
        },
        workingImpression: diagnosis,
        admission: {
          'consent': 'Patient seen and examined, please secure consent for admission and care.',
          'service': 'Please admit under the service of Dr. ______________; inform AP once admitted.',
          'disposition': 'ER / Ward / ICU',
          'diet': 'NPO / Diet as tolerated',
          'activity': 'Bed rest with bathroom privileges',
        },
        nursing: {
          'o2_support': 'Hook to O2 support to maintain SpO2 >= 94%',
          'vitals': 'Q1 hr',
          'neuro_vs': 'Q1 hr',
          'io_monitoring': 'Qshift',
        },
        ivFluids: ['Line 1: PNSS 1L to run at ___ cc/hr'],
        labsSelected: ['CBC, PLATELET COUNT', '12 ECG', 'S. CREATININE', 'S. ELECTROLYTES (NA, K, CL)'],
        statMedications: ['Not found in your uploaded references — verify manually'],
        maintenanceMedications: ['Not found in your uploaded references — verify manually'],
        specialOrders: ['Please inform Attending Physician once received at room and relay all results.'],
        wof: 'Notify MD for hypotension, desaturation, or clinical deterioration.',
        referrals: 'Refer to specialty service as indicated.',
      );
    }

    final contextBuffer = StringBuffer();
    for (final chunk in retrievedChunks) {
      contextBuffer.writeln("--- [Source: ${chunk.sourceFileName}, Sec.${chunk.pageOrSection}] ---");
      contextBuffer.writeln(chunk.content);
    }

    const systemInstruction = """
You are ED-STAT's strict clinical order-set formatter.
CRITICAL ANTI-HALLUCINATION RULE:
1. Build the Doctor's Order EXCLUSIVELY using facts, drug doses, fluids, and diagnostics explicitly written in the PROVIDED REFERENCE CONTEXT.
2. Append the exact citation tag [Source: <file>, Sec.<section>] to every medication, fluid, and diagnostic order.
3. If a drug dose or intervention is NOT in the PROVIDED REFERENCE CONTEXT, write: "Not found in your uploaded references — verify manually". NEVER invent doses.
4. Return ONLY valid JSON matching keys: title, category, is_emergency (bool), primary_survey (airway,breathing,circulation,disability,exposure), secondary_survey (symptoms,allergies,medications,past_history,last_meal,events), working_impression, admission (consent,service,disposition,diet,activity), nursing (o2_support,vitals,neuro_vs,io_monitoring), iv_fluids (list), labs_selected (list), stat_medications (list), maintenance_medications (list), special_orders (list), wof, referrals.
""";

    final response = await http.post(
      Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$geminiApiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "system_instruction": {"parts": [{"text": systemInstruction}]},
        "generationConfig": {"temperature": 0.0, "responseMimeType": "application/json"},
        "contents": [
          {
            "parts": [
              {"text": "DIAGNOSIS: $diagnosis\n\nPROVIDED REFERENCE CONTEXT:\n${contextBuffer.toString()}"}
            ]
          }
        ]
      }),
    );

    final decoded = jsonDecode(response.body);
    final rawJsonText = decoded['candidates'][0]['content']['parts'][0]['text'] as String;
    final parsed = Map<String, dynamic>.from(jsonDecode(rawJsonText));
    parsed['id'] = const Uuid().v4();
    parsed['updated_at'] = DateTime.now().toUtc().toIso8601String();
    return DoctorOrderSet.fromJson(parsed);
  }
}
