import 'package:flutter/material.dart';
import '../models/order_set_model.dart';
import '../services/local_db_service.dart';
import '../theme/app_theme.dart';
import 'ai_order_generator_modal.dart';
import 'manual_order_builder_screen.dart';

class OrderSetsScreen extends StatefulWidget {
  final Function(DoctorOrderSet) onSelectOrderForPatient;

  const OrderSetsScreen({
    super.key,
    required this.onSelectOrderForPatient,
  });

  @override
  State<OrderSetsScreen> createState() => _OrderSetsScreenState();
}

class _OrderSetsScreenState extends State<OrderSetsScreen> {
  List<DoctorOrderSet> _allSets = [];
  String _searchQuery = '';
  String _filterType = 'All'; // All | Emergency | Normal

  @override
  void initState() {
    super.initState();
    _loadSets();
  }

  Future<void> _loadSets() async {
    final sets = await LocalDbService.getOrderSets();
    if (mounted) setState(() => _allSets = sets);
  }

  Future<void> _openAiGenerator() async {
    final created = await showModalBottomSheet<DoctorOrderSet>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AiOrderGeneratorModal(),
    );
    if (created != null) {
      await LocalDbService.upsertOrderSet(created);
      await _loadSets();
      widget.onSelectOrderForPatient(created);
    }
  }

  Future<void> _openManualBuilder({DoctorOrderSet? existing}) async {
    final saved = await Navigator.push<DoctorOrderSet>(
      context,
      MaterialPageRoute(
        builder: (_) => ManualOrderBuilderScreen(initialOrderSet: existing),
      ),
    );
    if (saved != null) {
      await LocalDbService.upsertOrderSet(saved);
      await _loadSets();
      widget.onSelectOrderForPatient(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _allSets.where((s) {
      final matchesFilter = _filterType == 'All' ||
          (_filterType == 'Emergency' && s.isEmergency) ||
          (_filterType == 'Normal' && !s.isEmergency);
      final matchesSearch = _searchQuery.isEmpty ||
          s.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.workingImpression.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesFilter && matchesSearch;
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _ActionCard(
                  title: 'AI Diagnosis Order',
                  subtitle: 'Reference-Grounded',
                  icon: Icons.auto_awesome,
                  color: ClinicalColors.normalGreen,
                  onTap: _openAiGenerator,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionCard(
                  title: 'Manual Order Entry',
                  subtitle: "Assessment + Doctor's Order",
                  icon: Icons.edit_document,
                  color: ClinicalColors.emergencyRed,
                  onTap: () => _openManualBuilder(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          TextField(
            decoration: InputDecoration(
              hintText: 'Search diagnosis or standing order...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _filterType == 'All',
                onSelected: (_) => setState(() => _filterType = 'All'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Emergency (Red)'),
                selectedColor: ClinicalColors.emergencyRed.withOpacity(0.2),
                selected: _filterType == 'Emergency',
                onSelected: (_) => setState(() => _filterType = 'Emergency'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Normal / Routine (Green)'),
                selectedColor: ClinicalColors.normalGreen.withOpacity(0.2),
                selected: _filterType == 'Normal',
                onSelected: (_) => setState(() => _filterType = 'Normal'),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, idx) {
                final item = filtered[idx];
                final badgeColor = item.isEmergency
                    ? ClinicalColors.emergencyRed
                    : ClinicalColors.normalGreen;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: badgeColor, width: 1.5),
                  ),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: badgeColor.withOpacity(0.15),
                      child: Icon(
                        item.isEmergency ? Icons.emergency : Icons.check_circle,
                        color: badgeColor,
                      ),
                    ),
                    title: Text(item.title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      '${item.isEmergency ? "EMERGENCY" : "NORMAL / ROUTINE"} • ${item.statMedications.length} STAT • ${item.labsSelected.length} Labs',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: badgeColor),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit Assessment & Order',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openManualBuilder(existing: item),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: badgeColor,
                            foregroundColor: ClinicalColors.pureWhite,
                          ),
                          onPressed: () => widget.onSelectOrderForPatient(item),
                          child: const Text('Use'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 8),
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14, color: color)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}
