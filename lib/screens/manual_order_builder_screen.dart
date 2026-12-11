import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/medication_model.dart';
import '../models/order_set_model.dart';
import '../services/local_db_service.dart';
import '../theme/app_theme.dart';

class ManualOrderBuilderScreen extends StatefulWidget {
  final DoctorOrderSet? initialOrderSet;

  const ManualOrderBuilderScreen({super.key, this.initialOrderSet});

  @override
  State<ManualOrderBuilderScreen> createState() =>
      _ManualOrderBuilderScreenState();
}

class _ManualOrderBuilderScreenState extends State<ManualOrderBuilderScreen> {
  late TextEditingController _titleCtrl;
  late TextEditingController _airwayCtrl;
  late TextEditingController _breathingCtrl;
  late TextEditingController _circCtrl;
  late TextEditingController _disabilityCtrl;
  late TextEditingController _exposureCtrl;
  late TextEditingController _sympCtrl;
  late TextEditingController _allergyCtrl;
  late TextEditingController _medsHistCtrl;
  late TextEditingController _pmhCtrl;
  late TextEditingController _lastMealCtrl;
  late TextEditingController _eventsCtrl;
  late TextEditingController _impressionCtrl;
  late TextEditingController _serviceCtrl;
  late TextEditingController _dispositionCtrl;
  late TextEditingController _dietCtrl;
  late TextEditingController _activityCtrl;
  late TextEditingController _o2Ctrl;
  late TextEditingController _vitalsCtrl;
  late TextEditingController _ivCtrl;
  late TextEditingController _statMedsCtrl;
  late TextEditingController _maintMedsCtrl;
  late TextEditingController _specialCtrl;
  late TextEditingController _wofCtrl;
  late TextEditingController _referCtrl;

  final _quickFreeTypeCtrl = TextEditingController();
  String _quickTargetSection = 'EMERGENCY / STAT Meds';

  List<CustomMedication> _refMeds = [];
  bool _isEmergency = true;

  final List<String> _airwayPresets = [
    '[NORMAL] Patent, self-maintained, no stridor/secretions',
    '[EMERGENCY] Patent with airway adjunct (OPA/NPA)',
    '[EMERGENCY] Endotracheal tube in place, confirmed bilateral breath sounds',
    '[EMERGENCY] Threatened airway / stridor — prepare for RSI',
  ];

  final List<String> _breathingPresets = [
    '[NORMAL] Symmetrical chest expansion, clear breath sounds, SpO2 >= 95% on Room Air',
    '[EMERGENCY] Tachypneic, bibasilar crackles/rales, SpO2 ___%',
    '[EMERGENCY] Tachypneic, diffuse wheezing / prolonged expiration, SpO2 ___%',
    '[EMERGENCY] Subcostal/intercostal retractions, decreased breath sounds, SpO2 ___%',
  ];

  final List<String> _circPresets = [
    '[NORMAL] Normotensive, regular rhythm, strong peripheral pulses, CRT < 2 sec',
    '[EMERGENCY] Hypertensive BP >= 180/110 mmHg, regular rhythm',
    '[EMERGENCY] Hypotensive BP < 90/60 mmHg (MAP < 65), tachycardic, cold clammy extremities',
    '[EMERGENCY] Tachycardic, dry oral mucosa, sunken eyeballs, poor skin turgor',
  ];

  final List<String> _disabilityPresets = [
    '[NORMAL] GCS 15 (E4V5M6) | Pupils: 2-3mm EBRTL | No focal neuro deficit | RBS/CBG: ___ mg/dL',
    '[EMERGENCY] Drowsy / Lethargic GCS ___ | Pupils: ___mm | Check NIHSS & CBG',
    '[EMERGENCY] Unresponsive GCS ___ | Protect airway, STAT CBG & Cranial CT',
  ];

  final List<String> _o2Presets = [
    '[NORMAL] Room Air (Administer O2 ONLY if SpO2 < 94%)',
    '[NORMAL] O2 via Nasal Cannula at 2-4 LPM (Target SpO2 >= 94%)',
    '[EMERGENCY] O2 via Face Mask at 6-10 LPM',
    '[EMERGENCY] O2 via Non-Rebreather Mask (NRBM) at 10-15 LPM',
    '[EMERGENCY] CPAP: FiO2 60%, PEEP 7 cmH2O (Titrate to SpO2 >= 94%)',
    '[EMERGENCY] BiPAP: IPAP 12 / EPAP 6 cmH2O, FiO2 ___%',
    '[EMERGENCY] Hook to Mechanical Ventilator (AC/VC Mode)',
  ];

  final List<String> _monitoringPresets = [
    '[EMERGENCY] Q15 min + Hook to Cardiac Monitor + Pulse Oximetry',
    '[EMERGENCY] Q30 min until stable, then Q1 hr',
    '[NORMAL] Q1 hr Vital Signs + Strict Hourly I&O',
    '[NORMAL] Q4 hrs Vital Signs + I&O Qshift',
  ];

  final List<String> _availableLabs = [
    'CBC, PLATELET COUNT',
    'BLOOD TYPING',
    '12 ECG',
    'CHEST AP',
    'TROP 1',
    'S. CREATININE',
    'S. BUN',
    'PRO-BNP',
    'CBG',
    'S. ELECTROLYTES (NA, K, CL)',
    'S. MG, ICAL',
    'ABG / VBG',
    'PT/PTT',
    'ALST/AST',
    'ALKA PHOS',
    'BILIRUBIN',
    'ALBUMIN',
    'URINALYSIS',
    'PREGNANCY TEST',
    'STOOL EXAM',
    'POCUS',
    'UTZ WHOLE ABDOMEN',
    'PELVIS AP',
    'CRANIUM PLAIN CT',
  ];
  late Set<String> _selectedLabs;

  @override
  void initState() {
    super.initState();
    _loadReferenceMeds();
    final o = widget.initialOrderSet;
    _isEmergency = o?.isEmergency ?? true;
    _titleCtrl = TextEditingController(text: o?.title ?? '');
    _airwayCtrl = TextEditingController(
        text: o?.primarySurvey['airway'] ?? _airwayPresets.first);
    _breathingCtrl = TextEditingController(
        text: o?.primarySurvey['breathing'] ?? _breathingPresets.first);
    _circCtrl = TextEditingController(
        text: o?.primarySurvey['circulation'] ?? _circPresets.first);
    _disabilityCtrl = TextEditingController(
        text: o?.primarySurvey['disability'] ?? _disabilityPresets.first);
    _exposureCtrl = TextEditingController(
        text: o?.primarySurvey['exposure'] ?? '[NORMAL] No acute trauma or active bleeding noted');
    _sympCtrl = TextEditingController(text: o?.secondarySurvey['symptoms'] ?? '');
    _allergyCtrl = TextEditingController(text: o?.secondarySurvey['allergies'] ?? 'NKDA');
    _medsHistCtrl = TextEditingController(text: o?.secondarySurvey['medications'] ?? '');
    _pmhCtrl = TextEditingController(text: o?.secondarySurvey['past_history'] ?? '');
    _lastMealCtrl = TextEditingController(text: o?.secondarySurvey['last_meal'] ?? '');
    _eventsCtrl = TextEditingController(text: o?.secondarySurvey['events'] ?? '');
    _impressionCtrl = TextEditingController(text: o?.workingImpression ?? '');
    _serviceCtrl = TextEditingController(
        text: o?.admission['service'] ??
            'Please admit under the service of Dr. ______________; inform AP once admitted.');
    _dispositionCtrl = TextEditingController(
        text: o?.admission['disposition'] ?? 'ER / Ward / ICU');
    _dietCtrl = TextEditingController(
        text: o?.admission['diet'] ?? 'NPO / Diet as tolerated');
    _activityCtrl = TextEditingController(
        text: o?.admission['activity'] ?? 'Bed rest with bathroom privileges');
    _o2Ctrl = TextEditingController(
        text: o?.nursing['o2_support'] ?? _o2Presets[1]);
    _vitalsCtrl = TextEditingController(
        text: o?.nursing['vitals'] ?? _monitoringPresets[2]);
    _ivCtrl = TextEditingController(
        text: (o?.ivFluids ?? ['Line 1: 1L PNSS to run at 120 cc/hr x 3 cycles'])
            .join('\n'));
    _statMedsCtrl =
        TextEditingController(text: (o?.statMedications ?? []).join('\n'));
    _maintMedsCtrl = TextEditingController(
        text: (o?.maintenanceMedications ?? []).join('\n'));
    _specialCtrl = TextEditingController(
        text: (o?.specialOrders ??
                [
                  'Please inform Attending Physician once received at room and relay all results.'
                ])
            .join('\n'));
    _wofCtrl = TextEditingController(
        text: o?.wof ??
            'Notify MD for SBP < 90, HR < 60 or > 100, desaturation, or worsening symptoms.');
    _referCtrl = TextEditingController(
        text: o?.referrals ?? 'Refer to specialty service as indicated.');
    _selectedLabs = Set<String>.from(
        o?.labsSelected ?? ['CBC, PLATELET COUNT', '12 ECG']);
  }

  Future<void> _loadReferenceMeds() async {
    final list = await LocalDbService.getMedications();
    if (mounted) setState(() => _refMeds = list);
  }

  void _appendLineToController(TextEditingController ctrl, String line) {
    setState(() {
      final current = ctrl.text.trim();
      ctrl.text = current.isEmpty ? line : '$current\n$line';
    });
  }

  void _insertFreeTypedOrder() {
    final text = _quickFreeTypeCtrl.text.trim();
    if (text.isEmpty) return;

    if (_quickTargetSection == 'EMERGENCY / STAT Meds') {
      _appendLineToController(_statMedsCtrl, text);
    } else if (_quickTargetSection == 'NORMAL / Maintenance Meds') {
      _appendLineToController(_maintMedsCtrl, text);
    } else if (_quickTargetSection == 'IV Fluids') {
      _appendLineToController(_ivCtrl, text);
    } else {
      _appendLineToController(_specialCtrl, text);
    }
    _quickFreeTypeCtrl.clear();
  }

  void _save() {
    final result = DoctorOrderSet(
      id: widget.initialOrderSet?.id ?? const Uuid().v4(),
      title: _titleCtrl.text.trim().isEmpty
          ? (_impressionCtrl.text.trim().isEmpty
              ? "Custom Doctor's Order"
              : _impressionCtrl.text.trim())
          : _titleCtrl.text.trim(),
      category: _isEmergency ? 'Emergency' : 'Routine / Ward',
      isEmergency: _isEmergency,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      primarySurvey: {
        'airway': _airwayCtrl.text,
        'breathing': _breathingCtrl.text,
        'circulation': _circCtrl.text,
        'disability': _disabilityCtrl.text,
        'exposure': _exposureCtrl.text,
      },
      secondarySurvey: {
        'symptoms': _sympCtrl.text,
        'allergies': _allergyCtrl.text,
        'medications': _medsHistCtrl.text,
        'past_history': _pmhCtrl.text,
        'last_meal': _lastMealCtrl.text,
        'events': _eventsCtrl.text,
      },
      workingImpression: _impressionCtrl.text,
      admission: {
        'consent':
            'Patient seen and examined, please secure consent for admission and care.',
        'service': _serviceCtrl.text,
        'disposition': _dispositionCtrl.text,
        'diet': _dietCtrl.text,
        'activity': _activityCtrl.text,
      },
      nursing: {
        'o2_support': _o2Ctrl.text,
        'vitals': _vitalsCtrl.text,
        'neuro_vs': 'Q1 hr',
        'io_monitoring': 'Qshift',
      },
      ivFluids: _ivCtrl.text
          .split('\n')
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      labsSelected: _selectedLabs.toList(),
      statMedications: _statMedsCtrl.text
          .split('\n')
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      maintenanceMedications: _maintMedsCtrl.text
          .split('\n')
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      specialOrders: _specialCtrl.text
          .split('\n')
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      wof: _wofCtrl.text,
      referrals: _referCtrl.text,
    );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Assessment & Doctor's Order"),
        actions: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: ClinicalColors.normalGreen,
              foregroundColor: ClinicalColors.pureWhite,
            ),
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Save & Use'),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Template / Case Title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Acuity Classification: ',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('EMERGENCY (Red)'),
                selectedColor: ClinicalColors.emergencyRed.withOpacity(0.25),
                selected: _isEmergency,
                onSelected: (_) => setState(() => _isEmergency = true),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('NORMAL / ROUTINE (Green)'),
                selectedColor: ClinicalColors.normalGreen.withOpacity(0.25),
                selected: !_isEmergency,
                onSelected: (_) => setState(() => _isEmergency = false),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _SectionCard(
            title: '1. PRIMARY SURVEY (ABCDE) — Green = Normal | Red = Emergency',
            accent: ClinicalColors.normalGreen,
            children: [
              _DropdownWithTextField(
                label: 'A — Airway Assessment',
                presets: _airwayPresets,
                controller: _airwayCtrl,
              ),
              const SizedBox(height: 8),
              _DropdownWithTextField(
                label: 'B — Breathing & Oxygenation',
                presets: _breathingPresets,
                controller: _breathingCtrl,
              ),
              const SizedBox(height: 8),
              _DropdownWithTextField(
                label: 'C — Circulation & Perfusion',
                presets: _circPresets,
                controller: _circCtrl,
              ),
              const SizedBox(height: 8),
              _DropdownWithTextField(
                label: 'D — Disability (GCS, Pupils, RBS/CBG)',
                presets: _disabilityPresets,
                controller: _disabilityCtrl,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _exposureCtrl,
                decoration: const InputDecoration(
                  labelText: 'E — Exposure & Focused Physical Exam (Free Type)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),

          _SectionCard(
            title: '2. SECONDARY SURVEY (SAMPLE) & WORKING IMPRESSION',
            accent: ClinicalColors.normalGreen,
            children: [
              TextField(
                controller: _impressionCtrl,
                decoration: const InputDecoration(
                  labelText: 'Working Impression / Diagnosis',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                  controller: _sympCtrl,
                  decoration: const InputDecoration(labelText: 'S — Chief Complaint & Symptoms')),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: _allergyCtrl,
                          decoration: const InputDecoration(labelText: 'A — Allergies (Safety Checked)'))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: TextField(
                          controller: _lastMealCtrl,
                          decoration: const InputDecoration(labelText: 'L — Last Meal / Intake'))),
                ],
              ),
              TextField(
                  controller: _medsHistCtrl,
                  decoration: const InputDecoration(labelText: 'M — Home Medications')),
              TextField(
                  controller: _pmhCtrl,
                  decoration: const InputDecoration(labelText: 'P — Past Medical History / Comorbidities')),
              TextField(
                  controller: _eventsCtrl,
                  decoration: const InputDecoration(labelText: 'E — Events Leading to ER Visit')),
            ],
          ),

          _SectionCard(
            title: '3. O2 SUPPORT, MONITORING & ADMISSION DROPDOWNS',
            accent: ClinicalColors.normalGreen,
            children: [
              _DropdownWithTextField(
                label: 'O2 Support Dropdown / Custom',
                presets: _o2Presets,
                controller: _o2Ctrl,
              ),
              const SizedBox(height: 8),
              _DropdownWithTextField(
                label: 'Vitals & Monitoring Dropdown / Custom',
                presets: _monitoringPresets,
                controller: _vitalsCtrl,
              ),
              const SizedBox(height: 8),
              TextField(
                  controller: _serviceCtrl,
                  decoration: const InputDecoration(labelText: 'Admitting Service')),
              TextField(
                  controller: _dispositionCtrl,
                  decoration: const InputDecoration(labelText: 'Room / Disposition')),
              TextField(
                  controller: _dietCtrl,
                  decoration: const InputDecoration(labelText: 'Diet')),
              TextField(
                  controller: _activityCtrl,
                  decoration: const InputDecoration(labelText: 'Activity')),
            ],
          ),

          _SectionCard(
            title: '4. EMERGENCY STAT MEDS (RED) & NORMAL MAINTENANCE (GREEN)',
            accent: ClinicalColors.emergencyRed,
            children: [
              if (_refMeds.isNotEmpty)
                DropdownButtonFormField<CustomMedication>(
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Insert Reference-Verified Medication / Drip',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _refMeds
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(
                              '${m.isEmergency ? "[EMERGENCY]" : "[NORMAL]"} ${m.genericName} (${m.brandName})',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: m.isEmergency
                                    ? ClinicalColors.emergencyRed
                                    : ClinicalColors.normalGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ))
                      .toList(),
                  onChanged: (med) {
                    if (med == null) return;
                    final line =
                        '${med.genericName} (${med.brandName}): ${med.notes}';
                    if (med.isEmergency || med.route == 'Continuous Drip') {
                      _appendLineToController(_statMedsCtrl, line);
                    } else {
                      _appendLineToController(_maintMedsCtrl, line);
                    }
                  },
                ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _quickFreeTypeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Free-Type Order Line...',
                        hintText: 'e.g., Omeprazole 40 mg IV NOW',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: _quickTargetSection,
                      isDense: true,
                      decoration: const InputDecoration(border: OutlineInputBorder()),
                      items: [
                        'EMERGENCY / STAT Meds',
                        'NORMAL / Maintenance Meds',
                        'IV Fluids',
                        'Special Orders',
                      ]
                          .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s, style: const TextStyle(fontSize: 11))))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _quickTargetSection = v ?? 'EMERGENCY / STAT Meds'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ClinicalColors.emergencyRed,
                      foregroundColor: ClinicalColors.pureWhite,
                    ),
                    onPressed: _insertFreeTypedOrder,
                    child: const Text('+ Add'),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              TextField(
                controller: _statMedsCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'EMERGENCY / STAT Medications (Red)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _ivCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'IV Fluids',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _maintMedsCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'NORMAL / Maintenance Medications (Green)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),

          _SectionCard(
            title: '5. LABORATORY & IMAGING CHECKLIST',
            accent: ClinicalColors.normalGreen,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _availableLabs.map((lab) {
                  final active = _selectedLabs.contains(lab);
                  return FilterChip(
                    label: Text(lab, style: const TextStyle(fontSize: 11.5)),
                    selectedColor: ClinicalColors.normalGreen.withOpacity(0.22),
                    selected: active,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _selectedLabs.add(lab);
                        } else {
                          _selectedLabs.remove(lab);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),

          _SectionCard(
            title: '6. EMERGENCY WOF ALERTS & REFERRALS (RED)',
            accent: ClinicalColors.emergencyRed,
            children: [
              TextField(
                controller: _specialCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Special Orders'),
              ),
              TextField(
                controller: _wofCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Watch Out For (WOF - Emergency Triggers)'),
              ),
              TextField(
                controller: _referCtrl,
                decoration: const InputDecoration(labelText: 'Referrals'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DropdownWithTextField extends StatelessWidget {
  final String label;
  final List<String> presets;
  final TextEditingController controller;

  const _DropdownWithTextField({
    required this.label,
    required this.presets,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: InputDecoration(
            labelText: '$label (Quick Select)',
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          items: presets
              .map((p) => DropdownMenuItem(
                    value: p,
                    child: Text(
                      p,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.startsWith('[EMERGENCY]')
                            ? ClinicalColors.emergencyRed
                            : ClinicalColors.normalGreen,
                      ),
                    ),
                  ))
              .toList(),
          onChanged: (val) {
            if (val != null) controller.text = val;
          },
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Or type custom $label...',
            isDense: true,
            border: const OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Color accent;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.accent,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: accent, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 12.5, color: accent)),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}
