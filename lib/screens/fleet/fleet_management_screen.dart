import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/app_theme.dart';
import '../../core/formatters.dart';
import '../../models/app_user.dart';
import '../../models/fleet_model.dart';
import '../../services/fleet_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/responsive_layout.dart';

class FleetManagementScreen extends StatefulWidget {
  const FleetManagementScreen({super.key});

  @override
  State<FleetManagementScreen> createState() => _FleetManagementScreenState();
}

class _FleetManagementScreenState extends State<FleetManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FleetService _fleetService = FleetService();
  String _selectedStatusFilter = 'ALL';
  late final _vehicles = _fleetService.watchFleetVehicles();
  late final _drivers = _fleetService.watchTransporters();
  late final _maintenance = _fleetService.watchMaintenanceLogs();
  final _pendingDialogs = <BuildContext>{};

  Future<void> _save(
    BuildContext dialog,
    Future<Object?> Function() operation,
    String success,
  ) async {
    if (!_pendingDialogs.add(dialog)) return;
    void finish() => _pendingDialogs.remove(dialog);
    try {
      await operation();
      if (dialog.mounted && ModalRoute.of(dialog)?.isCurrent == true) {
        Navigator.of(dialog).pop();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success)));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to save: $error')),
        );
      }
    } finally {
      finish();
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '').trim();
    if (cleanNumber.isEmpty) return;
    final Uri launchUri = Uri(scheme: 'tel', path: cleanNumber);
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        await launchUrl(launchUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Could not launch phone call: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const StockLinkScreenTitle('Fleet',
            icon: Icons.directions_car_rounded),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_location_alt_rounded),
            tooltip: 'Add New Vehicle',
            onPressed: _showAddVehicleModal,
          ),
          IconButton(
            icon: const Icon(Icons.build_circle_rounded),
            tooltip: 'Log Maintenance',
            onPressed: _showAddMaintenanceModal,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: AppTheme.blue,
          indicatorWeight: 3,
          labelColor: AppTheme.blue,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: const [
            Tab(
                icon: Icon(Icons.local_shipping_rounded),
                text: 'Vehicles & GPS'),
            Tab(icon: Icon(Icons.badge_rounded), text: 'Drivers'),
            Tab(
                icon: Icon(Icons.home_repair_service_rounded),
                text: 'Servicing'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildVehiclesTab(),
          _buildDriversTab(),
          _buildServicingTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddVehicleModal,
        backgroundColor: AppTheme.blue,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Vehicle',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: VEHICLES & GPS TRACKING
  // ---------------------------------------------------------------------------

  Widget _buildVehiclesTab() {
    return StreamBuilder<List<FleetVehicle>>(
      stream: _vehicles,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Fleet data unavailable',
            message: '${snapshot.error}',
          );
        }

        final vehicles = snapshot.data ?? [];
        final totalCount = vehicles.length;
        final inTransitCount = vehicles.where((v) => v.isInTransit).length;
        final availableCount = vehicles.where((v) => v.isAvailable).length;
        final maintenanceCount = vehicles.where((v) => v.isMaintenance).length;

        final filteredVehicles = vehicles.where((v) {
          if (_selectedStatusFilter == 'IN_TRANSIT') return v.isInTransit;
          if (_selectedStatusFilter == 'AVAILABLE') return v.isAvailable;
          if (_selectedStatusFilter == 'MAINTENANCE') return v.isMaintenance;
          return true;
        }).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            ResponsiveTiles(
              children: [
                _summaryCard('Total vehicles', '$totalCount', AppTheme.navy,
                    Icons.directions_bus_rounded),
                _summaryCard('In transit', '$inTransitCount', AppTheme.blue,
                    Icons.local_shipping_rounded),
                _summaryCard('Available', '$availableCount', AppTheme.success,
                    Icons.check_circle_rounded),
                _summaryCard('In service', '$maintenanceCount',
                    AppTheme.warning, Icons.engineering_rounded),
              ],
            ),
            const SizedBox(height: 16),

            // Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip('ALL', 'All Vehicles ($totalCount)'),
                  const SizedBox(width: 8),
                  _filterChip('IN_TRANSIT', 'In Transit ($inTransitCount)'),
                  const SizedBox(width: 8),
                  _filterChip('AVAILABLE', 'Available ($availableCount)'),
                  const SizedBox(width: 8),
                  _filterChip('MAINTENANCE', 'Maintenance ($maintenanceCount)'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (filteredVehicles.isEmpty)
              const EmptyState(
                icon: Icons.local_shipping_outlined,
                title: 'No vehicles found',
                message: 'No vehicles match the selected filter.',
              )
            else
              ...filteredVehicles.map((vehicle) => _buildVehicleCard(vehicle)),
          ],
        );
      },
    );
  }

  Widget _summaryCard(String title, String count, Color color, IconData icon) {
    return Container(
      decoration: AppTheme.cardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 10),
        Text(count, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(title,
            style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _filterChip(String key, String label) {
    final isSelected = _selectedStatusFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppTheme.navy,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppTheme.navy,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      onSelected: (val) {
        if (val) setState(() => _selectedStatusFilter = key);
      },
    );
  }

  Widget _buildVehicleCard(FleetVehicle vehicle) {
    final statusColor = vehicle.isInTransit
        ? AppTheme.blue
        : vehicle.isAvailable
            ? AppTheme.success
            : vehicle.isMaintenance
                ? AppTheme.warning
                : Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Vehicle Number, Model, Status Badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    vehicle.vehicleType.toLowerCase().contains('van')
                        ? Icons.airport_shuttle_rounded
                        : vehicle.vehicleType.toLowerCase().contains('pickup')
                            ? Icons.fire_truck_rounded
                            : Icons.local_shipping_rounded,
                    color: statusColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.plateNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppTheme.navy,
                        ),
                      ),
                      Text(
                        '${vehicle.vehicleModel} • ${vehicle.capacityKg.toStringAsFixed(0)} kg',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    vehicle.statusDisplay.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // Location & Telemetry Details
            Row(
              children: [
                const Icon(Icons.location_on_rounded,
                    size: 16, color: AppTheme.blue),
                const SizedBox(width: 6),
                Text(
                  '${vehicle.currentCity} (${vehicle.currentLatitude.toStringAsFixed(4)}, ${vehicle.currentLongitude.toStringAsFixed(4)})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.navy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.speed_rounded,
                    size: 16, color: Colors.amber.shade800),
                const SizedBox(width: 6),
                Text(
                  'Speed: ${vehicle.speedKmH.toStringAsFixed(0)} km/h',
                  style:
                      const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
                const SizedBox(width: 16),
                Icon(Icons.local_gas_station_rounded,
                    size: 16,
                    color: vehicle.fuelLevelPercent < 30
                        ? Colors.red
                        : Colors.green),
                const SizedBox(width: 6),
                Text(
                  'Fuel: ${vehicle.fuelLevelPercent}%',
                  style:
                      const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Driver Info
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F7F7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_rounded,
                      size: 18, color: AppTheme.navy),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      vehicle.assignedDriverName.isNotEmpty
                          ? 'Driver: ${vehicle.assignedDriverName}'
                          : 'Driver: Unassigned',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: vehicle.assignedDriverName.isNotEmpty
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: vehicle.assignedDriverName.isNotEmpty
                            ? AppTheme.navy
                            : Colors.grey,
                      ),
                    ),
                  ),
                  if (vehicle.assignedDriverPhone.isNotEmpty)
                    InkWell(
                      onTap: () => _makePhoneCall(vehicle.assignedDriverPhone),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.phone_rounded,
                                size: 14, color: AppTheme.success),
                            SizedBox(width: 4),
                            Text(
                              'Call',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Actions Row
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.blue),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _showUpdateStatusModal(vehicle),
                    icon: const Icon(Icons.edit_location_alt_rounded, size: 16),
                    label: const Text('Update GPS/Status',
                        style: TextStyle(fontSize: 11)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.navy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _showAssignDriverModal(vehicle),
                    icon: const Icon(Icons.person_add_rounded,
                        size: 16, color: Colors.white),
                    label: const Text(
                      'Assign Driver',
                      style: TextStyle(fontSize: 11, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: DRIVERS ROSTER & PENALTIES
  // ---------------------------------------------------------------------------

  Widget _buildDriversTab() {
    return StreamBuilder<List<AppUser>>(
      stream: _drivers,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Transporter roster unavailable',
            message: '${snapshot.error}',
          );
        }

        final drivers = snapshot.data ?? [];

        if (drivers.isEmpty) {
          return const EmptyState(
            icon: Icons.badge_outlined,
            title: 'No Transporters Found',
            message:
                'Registered drivers with the "transporter" role will appear here.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: drivers.length,
          itemBuilder: (context, index) {
            final driver = drivers[index];
            final demerits = driver.demeritPoints;
            final isBanned = driver.isBanned;

            final riskColor = isBanned
                ? AppTheme.error
                : demerits >= 5
                    ? Colors.red
                    : demerits >= 3
                        ? Colors.orange
                        : AppTheme.success;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppTheme.blue.withValues(alpha: 0.1),
                          child: const Icon(Icons.person_rounded,
                              color: AppTheme.blue),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                driver.displayName.isNotEmpty
                                    ? driver.displayName
                                    : 'Transporter Driver',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color: AppTheme.navy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Vehicle: ${driver.vehicleNumber.isNotEmpty ? driver.vehicleNumber : "Unassigned"} • ${driver.city}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: riskColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: riskColor),
                          ),
                          child: Text(
                            driver.demeritRiskLevel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: riskColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      spacing: 8,
                      overflowSpacing: 6,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.gavel_rounded,
                                size: 16, color: AppTheme.error),
                            const SizedBox(width: 4),
                            Text(
                              'Demerits: $demerits pts',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.navy,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            if (driver.phone.isNotEmpty)
                              TextButton.icon(
                                onPressed: () => _makePhoneCall(driver.phone),
                                icon: const Icon(Icons.phone_rounded,
                                    size: 14, color: AppTheme.success),
                                label: const Text('Call',
                                    style: TextStyle(
                                        fontSize: 11, color: AppTheme.success)),
                              ),
                            const SizedBox(width: 4),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.error,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _showIssuePenaltyModal(driver),
                              icon: const Icon(Icons.warning_rounded,
                                  size: 14, color: Colors.white),
                              label: const Text(
                                'Issue Penalty',
                                style: TextStyle(
                                    fontSize: 11, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: SERVICING & MAINTENANCE LOGS
  // ---------------------------------------------------------------------------

  Widget _buildServicingTab() {
    return StreamBuilder<List<FleetMaintenanceLog>>(
      stream: _maintenance,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.cloud_off,
            title: 'Maintenance history unavailable',
            message: '${snapshot.error}',
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final logs = snapshot.data ?? [];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.blue,
                padding: const EdgeInsets.all(14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _showAddMaintenanceModal,
              icon: const Icon(Icons.build_rounded, color: Colors.white),
              label: const Text(
                'Log New Maintenance Record',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (logs.isEmpty)
              const EmptyState(
                icon: Icons.home_repair_service_outlined,
                title: 'No maintenance records',
                message:
                    'Recorded vehicle maintenance and oil change logs will be displayed here.',
              )
            else
              ...logs.map((log) => _buildMaintenanceCard(log)),
          ],
        );
      },
    );
  }

  Widget _buildMaintenanceCard(FleetMaintenanceLog log) {
    final dateFormat = DateFormat('MMM dd, yyyy • hh:mm a');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              overflowSpacing: 6,
              children: [
                Text(
                  log.serviceType,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: AppTheme.navy,
                  ),
                ),
                Text(
                  Formatters.money(log.cost),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: AppTheme.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Vehicle Plate: ${log.vehiclePlate}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: AppTheme.blue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Serviced At: ${dateFormat.format(log.servicedAt)}',
              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
            if (log.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Notes: ${log.notes}',
                style:
                    const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MODALS & DIALOGS
  // ---------------------------------------------------------------------------

  void _showAddVehicleModal() {
    final plateCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final capacityCtrl = TextEditingController(text: '3000');
    final cityCtrl = TextEditingController(text: 'Islamabad');
    String selectedType = 'Truck';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add New Fleet Vehicle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: plateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Plate Number',
                    hintText: 'e.g. ISB-9921',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Model',
                    hintText: 'e.g. Isuzu 3-Ton Cargo',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedType,
                  decoration:
                      const InputDecoration(labelText: 'Vehicle Category'),
                  items: ['Truck', 'Van', 'Pickup', 'Heavy Cargo', 'Motorcycle']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedType = val);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: capacityCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Capacity (Kg)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cityCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Current City',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.blue),
              onPressed: () async {
                final plate = plateCtrl.text.trim();
                final model = modelCtrl.text.trim();
                if (plate.isEmpty || model.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please fill all required fields.')),
                  );
                  return;
                }
                final vehicle = FleetVehicle(
                  id: '',
                  plateNumber: plate,
                  vehicleModel: model,
                  vehicleType: selectedType,
                  capacityKg: double.tryParse(capacityCtrl.text) ?? double.nan,
                  currentCity: cityCtrl.text.trim().isEmpty
                      ? 'Islamabad'
                      : cityCtrl.text.trim(),
                  lastUpdated: DateTime.now(),
                );

                await _save(ctx, () => _fleetService.addVehicle(vehicle),
                    'Vehicle $plate added.');
              },
              child: const Text('Add Vehicle',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showUpdateStatusModal(FleetVehicle vehicle) {
    String selectedStatus = vehicle.status;
    final latCtrl =
        TextEditingController(text: vehicle.currentLatitude.toString());
    final lngCtrl =
        TextEditingController(text: vehicle.currentLongitude.toString());
    final speedCtrl =
        TextEditingController(text: vehicle.speedKmH.toStringAsFixed(0));
    final fuelCtrl =
        TextEditingController(text: vehicle.fuelLevelPercent.toString());

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          scrollable: true,
          title: Text('Update ${vehicle.plateNumber} GPS & Status'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: [
                    'available',
                    'in_transit',
                    'maintenance',
                    'idle'
                  ].contains(selectedStatus.toLowerCase())
                      ? selectedStatus.toLowerCase()
                      : 'available',
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(
                        value: 'available', child: Text('Available')),
                    DropdownMenuItem(
                        value: 'in_transit', child: Text('In Transit')),
                    DropdownMenuItem(
                        value: 'maintenance', child: Text('Maintenance')),
                    DropdownMenuItem(value: 'idle', child: Text('Idle')),
                  ],
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedStatus = val);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: latCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Latitude'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: lngCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Longitude'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: speedCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Speed (km/h)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fuelCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Fuel Level (%)'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _save(
                  ctx,
                  () => _fleetService.updateVehicleStatus(
                    vehicle.id,
                    selectedStatus,
                    lat: double.tryParse(latCtrl.text) ?? double.nan,
                    lng: double.tryParse(lngCtrl.text) ?? double.nan,
                    speed: double.tryParse(speedCtrl.text) ?? double.nan,
                    fuelLevel: int.tryParse(fuelCtrl.text) ?? -1,
                  ),
                  'Vehicle status and telemetry updated.',
                );
              },
              child: const Text('Save Telemetry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAssignDriverModal(FleetVehicle vehicle) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assign Driver to ${vehicle.plateNumber}'),
        content: StreamBuilder<List<AppUser>>(
          stream: _drivers,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final drivers = snapshot.data!.where((driver) => driver.isApproved);
            if (drivers.isEmpty) return const Text('No approved transporters.');
            return SingleChildScrollView(
                child: Column(
              mainAxisSize: MainAxisSize.min,
              children: drivers.map((driver) {
                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.blue,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  title: Text(driver.displayName.isNotEmpty
                      ? driver.displayName
                      : 'Transporter Driver'),
                  subtitle: Text(
                      driver.phone.isNotEmpty ? driver.phone : driver.email),
                  onTap: () async {
                    await _save(
                      ctx,
                      () => _fleetService.assignDriver(
                        vehicleId: vehicle.id,
                        driverUid: driver.uid,
                      ),
                      'Assigned ${driver.displayName} to ${vehicle.plateNumber}.',
                    );
                  },
                );
              }).toList(),
            ));
          },
        ),
        actions: [
          if (vehicle.assignedDriverUid.isNotEmpty)
            TextButton(
              onPressed: () => _save(
                ctx,
                () => _fleetService.unassignDriver(vehicle.id),
                'Driver removed.',
              ),
              child: const Text('Remove driver'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showAddMaintenanceModal() {
    final costCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String? selectedVehicleId;
    String? selectedPlate;
    String selectedServiceType = 'Oil Change';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          scrollable: true,
          title: const Text('Log Maintenance Service'),
          content: StreamBuilder<List<FleetVehicle>>(
            stream: _vehicles,
            builder: (context, snapshot) {
              final vehicles = snapshot.data ?? [];
              if (selectedVehicleId == null && vehicles.isNotEmpty) {
                selectedVehicleId = vehicles.first.id;
                selectedPlate = vehicles.first.plateNumber;
              }

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedVehicleId,
                      decoration:
                          const InputDecoration(labelText: 'Select Vehicle'),
                      items: vehicles.map((v) {
                        return DropdownMenuItem(
                          value: v.id,
                          child: Text('${v.plateNumber} (${v.vehicleModel})'),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedVehicleId = val;
                            selectedPlate = vehicles
                                .firstWhere((v) => v.id == val)
                                .plateNumber;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedServiceType,
                      decoration:
                          const InputDecoration(labelText: 'Service Type'),
                      items: [
                        'Oil Change',
                        'Tire Replacement',
                        'Engine Service',
                        'Brake Overhaul',
                        'General Inspection',
                        'Transmission Repair'
                      ]
                          .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedServiceType = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: costCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cost (PKR)',
                        hintText: 'e.g. 15000',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Service Notes / Workshop',
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.blue),
              onPressed: () async {
                if (selectedVehicleId == null) return;
                final log = FleetMaintenanceLog(
                  id: '',
                  vehicleId: selectedVehicleId!,
                  vehiclePlate: selectedPlate ?? '',
                  serviceType: selectedServiceType,
                  cost: double.tryParse(costCtrl.text) ??
                      (costCtrl.text.trim().isEmpty ? 0.0 : double.nan),
                  servicedAt: DateTime.now(),
                  notes: notesCtrl.text.trim(),
                );

                await _save(ctx, () => _fleetService.addMaintenanceLog(log),
                    'Maintenance recorded.');
              },
              child: const Text('Save Record',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showIssuePenaltyModal(AppUser driver) {
    final reasonCtrl =
        TextEditingController(text: 'Late delivery & SLA violation');
    final deductionCtrl = TextEditingController(text: '2000');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text('Issue Penalty to ${driver.displayName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Penalty Reason'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: deductionCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Salary Deduction (PKR)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () async {
              final reason = reasonCtrl.text.trim();
              final deduction =
                  double.tryParse(deductionCtrl.text) ?? double.nan;

              await _save(
                ctx,
                () => _fleetService.issueDriverPenalty(
                  driverUid: driver.uid,
                  driverName: driver.displayName,
                  reason: reason,
                  salaryDeduction: deduction,
                ),
                'Demerit point issued. Any deduction amount was recorded in the log.',
              );
            },
            child: const Text('Issue Penalty',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
