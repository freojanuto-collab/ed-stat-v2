import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../models/order_set_model.dart';
import '../services/clinical_safety_service.dart';
import '../services/doctors_order_pdf_service.dart';
import '../services/local_db_service.dart';
import '../theme/app_theme.dart';
import 'manual_order_builder_screen.dart';

class ActivePatientScreen extends StatefulWidget {
  final DoctorOrderSet? orderSet;
  final Function(DoctorOrderSet) onOrderUpdated;

  const ActivePatientScreen({
    super.key,
    required this.orderSet,
    required this.onOrderUpdated,
  });

  @override
  State<ActivePatientScreen> createState() => _ActivePatientScreenState();
}

class _ActivePatientScreenState extends State<ActivePatientScreen> {
  final _facilityCtrl = TextEditingController(text: "DOCTOR'S ORDER");
  final _nameCtrl = TextEditingController();
  final _ageSexCtrl = TextEditingController();
  final _roomCtrl = TextEditingController(text: 'ER / CCU');
  final _weightCtrl = TextEditingController();

  final _doctorNameCtrl =
      TextEditingController(text: 'FREOMEL RYAN E. JANUTO, MD');
  final _licenseCtrl = TextEditingController(text: '145966');
  final _attendingEmCtrl = TextEditingController();

  final _freeTypeOrderCtrl = TextEditingController();
  String _freeTypeCategory = 'EMERGENCY / STAT';

  double? get _weightKg => double.tryParse(_weightCtrl.text.trim());

  @override
  void initState() {
    super.initState();
    _loadPhysicianProfile();
  }

  Future<void> _loadPhysicianProfile() async {
    final prof = await LocalDbService.getPhysicianProfile();
    if (!mounted) return;
    setState(() {
      _doctorNameCtrl.text = prof['doctor_name'] ?? 'FREOMEL RYAN E. JANUTO, MD';
      _licenseCtrl.text = prof['license_no'] ?? '145966';
      _attendingEmCtrl.text = prof['attending_em'] ?? '';
    });
  }

  Future<void> _savePhysicianProfile() async {
    await LocalDbService.savePhysicianProfile(
      doctorName: _doctorNameCtrl.text.trim(),
      licenseNo: _licenseCtrl.text.trim(),
      attendingEm: _attendingEmCtrl.text.trim(),
    );
  }

  void _addFreeTypeToActiveOrder() {
    if (widget.orderSet == null) return;
    final line = _freeTypeOrderCtrl.text.trim();
    if (line.isEmpty) return;

    final updated = widget.orderSet!.copyWith();
    if (_freeTypeCategory == 'EMERGENCY / STAT') {
      updated.statMedications.add(line);
    } else if (_freeTypeCategory == 'NORMAL / MAINT') {
      updated.maintenanceMedications.add(line);
    } else {
      updated.specialOrders.add(line);
    }
    _freeTypeOrderCtrl.clear();
    widget.onOrderUpdated(updated);
  }

  Future<void> _runSafetyAuditAndPrint() async {
    if (widget.orderSet == null) return;
    await _savePhysicianProfile();

    final alerts = ClinicalSafetyService.auditOrderBeforePrint(
      orderSet: widget.orderSet!,
      weightKg: _weightKg,
    );

    bool acknowledged = false;

    final proceed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(
                alerts.isNotEmpty ? Icons.gpp_bad : Icons.verified_user,
                color: alerts.isNotEmpty
                    ? ClinicalColors.emergencyRed
                    : ClinicalColors.normalGreen,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Pre-Print Clinical Safety & Liability Check',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (alerts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ClinicalColors.normalGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: ClinicalColors.normalGreen),
                    ),
                    child: const Text(
                      'NORMAL / SAFE: No automated weight, allergy, or contraindication conflicts detected.',
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: ClinicalColors.normalGreen),
                    ),
                  )
                else ...[
                  const Text(
                    'REVIEW EMERGENCY SAFETY ALERTS BEFORE PRINTING:',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: ClinicalColors.emergencyRed),
                  ),
                  const SizedBox(height: 8),
                  ...alerts.map(
                    (a) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ClinicalColors.emergencyRed.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: ClinicalColors.emergencyRed),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: ClinicalColors.emergencyRed)),
                          const SizedBox(height: 2),
                          Text(a.detail, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
                const Divider(height: 18),
                const Text(
                  'MEDICAL-LEGAL DISCLAIMER:\nED-STAT is a clinical decision-support aid. The ordering physician bears final professional responsibility for verifying patient weight, renal/hepatic adjustments, drug allergies, contraindications, and institutional protocols prior to signing and executing orders.',
                  style: TextStyle(fontSize: 11.5),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: ClinicalColors.normalGreen,
                  value: acknowledged,
                  onChanged: (v) =>
                      setDialogState(() => acknowledged = v ?? false),
                  title: const Text(
                    'I have verified all doses, drip rates, and contraindications for this patient.',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Go Back & Edit'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: acknowledged
                    ? ClinicalColors.emergencyRed
                    : Colors.grey,
                foregroundColor: ClinicalColors.pureWhite,
              ),
              onPressed: acknowledged ? () => Navigator.pop(ctx, true) : null,
              icon: const Icon(Icons.print),
              label: const Text('Confirm & Print PDF'),
            ),
          ],
        ),
      ),
    );

    if (proceed != true) return;

    final dateStr = DateFormat('MM/dd/yyyy HH:mm').format(DateTime.now());
    final pdfBytes = await DoctorsOrderPdfService.buildDoctorsOrderPdf(
      facilityTitle: _facilityCtrl.text.trim(),
      patientName: _nameCtrl.text.trim(),
      ageSex: _ageSexCtrl.text.trim(),
      room: _roomCtrl.text.trim(),
      weightKg: _weightKg,
      dateTimeStr: dateStr,
      doctorName: _doctorNameCtrl.text.trim(),
      licenseNo: _licenseCtrl.text.trim(),
      attendingEmPhysician: _attendingEmCtrl.text.trim(),
      orderSet: widget.orderSet!,
    );
    await Printing.layoutPdf(onLayout: (_) async => pdfBytes);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.orderSet;
    if (o == null) {
      return const Center(
          child: Text("Select or generate a Doctor's Order first."));
    }

    String w(String raw) => DoctorOrderSet.resolveWeightTokens(raw, _weightKg);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: o.isEmergency
                    ? ClinicalColors.emergencyRed
                    : ClinicalColors.normalGreen,
                width: 2,
              ),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _facilityCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Header Title',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Patient Name',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 82,
                    child: TextField(
                      controller: _weightCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Wt (kg)',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ageSexCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Age / Sex',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: _roomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Room / Unit',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final edited = await Navigator.push<DoctorOrderSet>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ManualOrderBuilderScreen(initialOrderSet: o),
                        ),
                      );
                      if (edited != null) widget.onOrderUpdated(edited);
                    },
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Edit Full'),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: ClinicalColors.emergencyRed,
                      foregroundColor: ClinicalColors.pureWhite,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                    ),
                    onPressed: _runSafetyAuditAndPrint,
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text('Print'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _doctorNameCtrl,
                      onChanged: (_) => _savePhysicianProfile(),
                      decoration: const InputDecoration(
                        labelText: 'Ordering Doctor',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _licenseCtrl,
                      onChanged: (_) => _savePhysicianProfile(),
                      decoration: const InputDecoration(
                        labelText: 'License No.',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _attendingEmCtrl,
                      onChanged: (_) => _savePhysicianProfile(),
                      decoration: const InputDecoration(
                        labelText: 'Attending EM Physician',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _freeTypeOrderCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Quick free-type order line to add...',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              DropdownButton<String>(
                value: _freeTypeCategory,
                items: ['EMERGENCY / STAT', 'NORMAL / MAINT', 'SPECIAL']
                    .map((e) => DropdownMenuItem(
                          value: e,
                          child: Text(e, style: const TextStyle(fontSize: 12)),
                        ))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _freeTypeCategory = v ?? 'EMERGENCY / STAT'),
              ),
              const SizedBox(width: 6),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _freeTypeCategory == 'NORMAL / MAINT'
                      ? ClinicalColors.normalGreen
                      : ClinicalColors.emergencyRed,
                  foregroundColor: ClinicalColors.pureWhite,
                ),
                onPressed: _addFreeTypeToActiveOrder,
                child: const Text('+ Add'),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _OrderBlock(
                title: 'PRIMARY & SECONDARY ASSESSMENT (PROGRESS NOTE)',
                color: o.isEmergency
                    ? ClinicalColors.emergencyRed
                    : ClinicalColors.normalGreen,
                lines: [
                  'Working Impression: ${o.workingImpression}',
                  'A (Airway): ${o.primarySurvey['airway'] ?? ''}',
                  'B (Breathing): ${o.primarySurvey['breathing'] ?? ''}',
                  'C (Circulation): ${o.primarySurvey['circulation'] ?? ''}',
                  'D (Disability): ${o.primarySurvey['disability'] ?? ''}',
                  'E (Exposure): ${o.primarySurvey['exposure'] ?? ''}',
                  'SAMPLE: S: ${o.secondarySurvey['symptoms'] ?? ''} | A: ${o.secondarySurvey['allergies'] ?? ''} | M: ${o.secondarySurvey['medications'] ?? ''} | P: ${o.secondarySurvey['past_history'] ?? ''}',
                ],
              ),
              _OrderBlock(
                title: 'ADMISSION, O2 SUPPORT & MONITORING (NORMAL / ROUTINE)',
                color: ClinicalColors.normalGreen,
                lines: [
                  o.admission['consent'] ?? '',
                  o.admission['service'] ?? '',
                  'Disposition: ${o.admission['disposition']}',
                  'O2 Support: ${o.nursing['o2_support']}',
                  'Vitals: ${o.nursing['vitals']}',
                  'Diet: ${o.admission['diet']} | Activity: ${o.admission['activity']}',
                ],
              ),
              _OrderBlock(
                title: 'LABORATORY & IMAGING CHECKLIST',
                color: ClinicalColors.normalGreen,
                lines: o.labsSelected.map((l) => '[✓] $l').toList(),
              ),
              _OrderBlock(
                title: 'EMERGENCY / STAT MEDICATIONS (RED)',
                color: ClinicalColors.emergencyRed,
                lines: o.statMedications.map((m) => w(m)).toList(),
              ),
              _OrderBlock(
                title: 'NORMAL / MAINTENANCE MEDS & IV FLUIDS (GREEN)',
                color: ClinicalColors.normalGreen,
                lines: [
                  ...o.ivFluids.map((iv) => w(iv)),
                  ...o.maintenanceMedications.map((m) => w(m)),
                ],
              ),
              _OrderBlock(
                title: 'EMERGENCY WOF ALERTS & REFERRALS (RED)',
                color: ClinicalColors.emergencyRed,
                lines: [
                  ...o.specialOrders.map((s) => w(s)),
                  'WOF: ${o.wof}',
                  'REFER: ${o.referrals}',
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OrderBlock extends StatelessWidget {
  final String title;
  final Color color;
  final List<String> lines;

  const _OrderBlock({
    required this.title,
    required this.color,
    required this.lines,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 12, color: color)),
            const Divider(height: 12),
            ...lines.where((l) => l.trim().isNotEmpty).map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $line', style: const TextStyle(fontSize: 13)),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
