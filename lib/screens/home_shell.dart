import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/order_set_model.dart';
import '../services/local_db_service.dart';
import '../theme/app_theme.dart';
import 'order_sets_screen.dart';
import 'active_patient_screen.dart';
import 'dose_calculator_screen.dart';
import 'reference_vault_screen.dart';

class HomeShell extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  const HomeShell({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  DoctorOrderSet? _activeOrderSet;

  @override
  void initState() {
    super.initState();
    _initDefaultActiveOrder();
  }

  Future<void> _initDefaultActiveOrder() async {
    final sets = await LocalDbService.getOrderSets();
    if (sets.isNotEmpty && mounted) {
      setState(() => _activeOrderSet = sets.first);
    }
  }

  void _loadOrderToActivePatient(DoctorOrderSet orderSet) {
    setState(() {
      _activeOrderSet = orderSet;
      _selectedIndex = 1;
    });
  }

  void _insertCalculatedLineIntoActiveOrder(String line, {required bool isEmergency}) {
    if (_activeOrderSet == null) return;
    setState(() {
      if (isEmergency) {
        _activeOrderSet!.statMedications.add(line);
      } else {
        _activeOrderSet!.maintenanceMedications.add(line);
      }
      _selectedIndex = 1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added to ${isEmergency ? "EMERGENCY / STAT" : "NORMAL / MAINTENANCE"} Orders!'),
        backgroundColor: isEmergency ? ClinicalColors.emergencyRed : ClinicalColors.normalGreen,
      ),
    );
  }

  Future<void> _copyBackupJson() async {
    final jsonStr = await LocalDbService.exportFullBackupJson();
    await Clipboard.setData(ClipboardData(text: jsonStr));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Full JSON backup copied to clipboard — paste into Google Drive / Keep!'),
        backgroundColor: ClinicalColors.normalGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      OrderSetsScreen(
        onSelectOrderForPatient: _loadOrderToActivePatient,
      ),
      ActivePatientScreen(
        orderSet: _activeOrderSet,
        onOrderUpdated: (updated) {
          setState(() => _activeOrderSet = updated);
        },
      ),
      DoseCalculatorScreen(
        onInsertOrderLine: _insertCalculatedLineIntoActiveOrder,
      ),
      const ReferenceVaultScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: ClinicalColors.emergencyRed,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                children: [
                  Icon(Icons.monitor_heart, color: ClinicalColors.pureWhite, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'ED-STAT',
                    style: TextStyle(
                      color: ClinicalColors.pureWhite,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ClinicalColors.normalGreen.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ClinicalColors.normalGreen),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, size: 14, color: ClinicalColors.normalGreen),
                  SizedBox(width: 5),
                  Text(
                    'Offline Ready',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: ClinicalColors.normalGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Copy Backup JSON for Google Drive',
            icon: const Icon(Icons.cloud_upload_outlined),
            onPressed: _copyBackupJson,
          ),
          IconButton(
            tooltip: widget.isDarkMode ? 'Light Mode' : 'Black Night-Shift Mode',
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.folder_special_outlined),
            selectedIcon: Icon(Icons.folder_special, color: ClinicalColors.emergencyRed),
            label: 'Order Sets',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_ind_outlined),
            selectedIcon: Icon(Icons.assignment_ind, color: ClinicalColors.emergencyRed),
            label: 'Active Patient',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate, color: ClinicalColors.normalGreen),
            label: 'Dose & Drip',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book, color: ClinicalColors.normalGreen),
            label: 'Ref Vault',
          ),
        ],
      ),
    );
  }
}
