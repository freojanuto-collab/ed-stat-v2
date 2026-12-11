class DoctorOrderSet {
  final String id;
  final String title;
  final String category;
  final bool isEmergency;
  final String updatedAt;
  final Map<String, String> primarySurvey;
  final Map<String, String> secondarySurvey;
  final String workingImpression;
  final Map<String, String> admission;
  final Map<String, String> nursing;
  final List<String> ivFluids;
  final List<String> labsSelected;
  final List<String> statMedications;
  final List<String> maintenanceMedications;
  final List<String> specialOrders;
  final String wof;
  final String referrals;

  DoctorOrderSet({
    required this.id,
    required this.title,
    required this.category,
    required this.isEmergency,
    required this.updatedAt,
    required this.primarySurvey,
    required this.secondarySurvey,
    required this.workingImpression,
    required this.admission,
    required this.nursing,
    required this.ivFluids,
    required this.labsSelected,
    required this.statMedications,
    required this.maintenanceMedications,
    required this.specialOrders,
    required this.wof,
    required this.referrals,
  });

  DoctorOrderSet copyWith({
    String? title,
    String? category,
    bool? isEmergency,
    Map<String, String>? primarySurvey,
    Map<String, String>? secondarySurvey,
    String? workingImpression,
    Map<String, String>? admission,
    Map<String, String>? nursing,
    List<String>? ivFluids,
    List<String>? labsSelected,
    List<String>? statMedications,
    List<String>? maintenanceMedications,
    List<String>? specialOrders,
    String? wof,
    String? referrals,
  }) {
    return DoctorOrderSet(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      isEmergency: isEmergency ?? this.isEmergency,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      primarySurvey: primarySurvey ?? Map<String, String>.from(this.primarySurvey),
      secondarySurvey: secondarySurvey ?? Map<String, String>.from(this.secondarySurvey),
      workingImpression: workingImpression ?? this.workingImpression,
      admission: admission ?? Map<String, String>.from(this.admission),
      nursing: nursing ?? Map<String, String>.from(this.nursing),
      ivFluids: ivFluids ?? List<String>.from(this.ivFluids),
      labsSelected: labsSelected ?? List<String>.from(this.labsSelected),
      statMedications: statMedications ?? List<String>.from(this.statMedications),
      maintenanceMedications: maintenanceMedications ?? List<String>.from(this.maintenanceMedications),
      specialOrders: specialOrders ?? List<String>.from(this.specialOrders),
      wof: wof ?? this.wof,
      referrals: referrals ?? this.referrals,
    );
  }

  factory DoctorOrderSet.fromJson(Map<String, dynamic> json) {
    final rawSec = json['secondary_survey'];
    Map<String, String> secMap;
    if (rawSec is Map) {
      secMap = Map<String, String>.from(rawSec);
    } else {
      secMap = {
        'symptoms': rawSec?.toString() ?? '',
        'allergies': 'NKDA',
        'medications': '',
        'past_history': '',
        'last_meal': '',
        'events': '',
      };
    }

    return DoctorOrderSet(
      id: json['id'] ?? '',
      title: json['title'] ?? 'Untitled Order Set',
      category: json['category'] ?? 'Emergency',
      isEmergency: json['is_emergency'] ?? true,
      updatedAt: json['updated_at'] ?? DateTime.now().toUtc().toIso8601String(),
      primarySurvey: Map<String, String>.from(json['primary_survey'] ?? {}),
      secondarySurvey: secMap,
      workingImpression: json['working_impression'] ?? '',
      admission: Map<String, String>.from(json['admission'] ?? {}),
      nursing: Map<String, String>.from(json['nursing'] ?? {}),
      ivFluids: List<String>.from(json['iv_fluids'] ?? []),
      labsSelected: List<String>.from(json['labs_selected'] ?? []),
      statMedications: List<String>.from(json['stat_medications'] ?? []),
      maintenanceMedications:
          List<String>.from(json['maintenance_medications'] ?? []),
      specialOrders: List<String>.from(json['special_orders'] ?? []),
      wof: json['wof'] ?? '',
      referrals: json['referrals'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'is_emergency': isEmergency,
        'updated_at': updatedAt,
        'primary_survey': primarySurvey,
        'secondary_survey': secondarySurvey,
        'working_impression': workingImpression,
        'admission': admission,
        'nursing': nursing,
        'iv_fluids': ivFluids,
        'labs_selected': labsSelected,
        'stat_medications': statMedications,
        'maintenance_medications': maintenanceMedications,
        'special_orders': specialOrders,
        'wof': wof,
        'referrals': referrals,
      };

  static String resolveWeightTokens(String text, double? weightKg) {
    if (weightKg == null || weightKg <= 0) {
      return text.replaceAll(RegExp(r'\{WEIGHT\*[0-9.]+\}'), '___');
    }
    return text.replaceAllMapped(RegExp(r'\{WEIGHT\*([0-9.]+)\}'), (match) {
      final factor = double.tryParse(match.group(1) ?? '1') ?? 1.0;
      final val = weightKg * factor;
      return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1);
    });
  }
}
