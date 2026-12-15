import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/fleet_model.dart';
import 'audit_service.dart';
import 'demerit_service.dart';

class FleetService {
  final _db = FirebaseFirestore.instance;
  final _audit = AuditService();
  final _demerits = DemeritService();

  CollectionReference<Map<String, dynamic>> get _vehicles =>
      _db.collection('fleet_vehicles');
  CollectionReference<Map<String, dynamic>> get _maintenance =>
      _db.collection('fleet_maintenance');
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  Stream<List<FleetVehicle>> watchFleetVehicles() =>
      _vehicles.snapshots().map((snapshot) => snapshot.docs
          .map((doc) => FleetVehicle.fromMap(doc.id, doc.data()))
          .toList()
        ..sort((a, b) => a.plateNumber.compareTo(b.plateNumber)));

  Stream<List<AppUser>> watchTransporters() => _users
      .where('role', isEqualTo: 'transporter')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => AppUser.fromMap(doc.id, doc.data()))
          .toList());

  Future<String> addVehicle(FleetVehicle vehicle) async {
    final plate = vehicle.plateNumber.trim().toUpperCase();
    final key = plate.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (key.isEmpty ||
        vehicle.vehicleModel.trim().isEmpty ||
        !vehicle.capacityKg.isFinite ||
        vehicle.capacityKg <= 0) {
      throw ArgumentError('Enter a plate, model and positive capacity.');
    }
    final ref = _vehicles.doc(key);
    final legacy =
        await _vehicles.where('plateNumber', isEqualTo: plate).limit(1).get();
    if (legacy.docs.isNotEmpty) throw StateError('This plate already exists.');
    await _db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) {
        throw StateError('This plate already exists.');
      }
      tx.set(ref, vehicle.copyWith(plateNumber: plate).toMap());
      _audit.recordInTransaction(tx, 'FLEET_VEHICLE_ADDED', 'Added $plate');
    });
    return ref.id;
  }

  Future<void> updateVehicleStatus(
    String vehicleId,
    String newStatus, {
    double? lat,
    double? lng,
    int? fuelLevel,
    double? speed,
  }) async {
    if (!['available', 'in_transit', 'maintenance', 'idle']
            .contains(newStatus) ||
        (lat != null && (!lat.isFinite || lat.abs() > 90)) ||
        (lng != null && (!lng.isFinite || lng.abs() > 180)) ||
        (speed != null && (!speed.isFinite || speed < 0)) ||
        (fuelLevel != null && (fuelLevel < 0 || fuelLevel > 100))) {
      throw ArgumentError('Enter valid coordinates, speed and fuel level.');
    }
    final ref = _vehicles.doc(vehicleId);
    await _db.runTransaction((tx) async {
      final vehicle = await _readVehicle(tx, ref);
      if (newStatus == 'in_transit' && vehicle.assignedDriverUid.isEmpty) {
        throw StateError(
            'Assign a driver before marking a vehicle in transit.');
      }
      tx.update(ref, {
        'status': newStatus,
        'lastUpdated': DateTime.now().toIso8601String(),
        if (lat != null) 'currentLatitude': lat,
        if (lng != null) 'currentLongitude': lng,
        if (fuelLevel != null) 'fuelLevelPercent': fuelLevel,
        if (speed != null) 'speedKmH': speed,
      });
      _audit.recordInTransaction(tx, 'FLEET_STATUS_UPDATED',
          '${vehicle.plateNumber}: ${vehicle.status} → $newStatus');
    });
  }

  Future<void> assignDriver({
    required String vehicleId,
    required String driverUid,
  }) async {
    final ref = _vehicles.doc(vehicleId);
    final driverRef = _users.doc(driverUid);
    await _db.runTransaction((tx) async {
      final vehicle = await _readVehicle(tx, ref);
      if (vehicle.isInTransit) {
        throw StateError('End transit before changing the driver.');
      }
      final driverDoc = await tx.get(driverRef);
      final data = driverDoc.data();
      if (data == null ||
          data['role'] != 'transporter' ||
          data['approvalStatus'] != 'approved') {
        throw StateError('Select an approved transporter.');
      }
      final assignedVehicle = data['fleetVehicleId'];
      if (assignedVehicle is String &&
          assignedVehicle.isNotEmpty &&
          assignedVehicle != vehicleId) {
        throw StateError('This driver is already assigned to another vehicle.');
      }
      final oldDriver = await _readOtherDriver(tx, vehicle, driverUid);
      if (oldDriver?.data()?['fleetVehicleId'] == vehicleId) {
        tx.update(oldDriver!.reference, _unassignedVehicle);
      }
      final driver = AppUser.fromMap(driverUid, data);
      tx.update(ref, {
        'assignedDriverUid': driverUid,
        'assignedDriverName': driver.displayName,
        'assignedDriverPhone': driver.phone,
        'lastUpdated': DateTime.now().toIso8601String(),
      });
      tx.update(driverRef, {
        'fleetVehicleId': vehicleId,
        'vehicleNumber': vehicle.plateNumber,
        'vehicleModel': vehicle.vehicleModel,
      });
      _audit.recordInTransaction(tx, 'FLEET_DRIVER_ASSIGNED',
          'Assigned ${driver.displayName} to ${vehicle.plateNumber}');
    });
  }

  Future<void> unassignDriver(String vehicleId) async {
    final ref = _vehicles.doc(vehicleId);
    await _db.runTransaction((tx) async {
      final vehicle = await _readVehicle(tx, ref);
      if (vehicle.isInTransit) {
        throw StateError('End transit before removing the driver.');
      }
      if (vehicle.assignedDriverUid.isEmpty) return;
      final driver = await _readOtherDriver(tx, vehicle, '');
      if (driver?.data()?['fleetVehicleId'] == vehicleId) {
        tx.update(driver!.reference, _unassignedVehicle);
      }
      tx.update(ref, {
        'assignedDriverUid': '',
        'assignedDriverName': '',
        'assignedDriverPhone': '',
        'lastUpdated': DateTime.now().toIso8601String(),
      });
      _audit.recordInTransaction(tx, 'FLEET_DRIVER_UNASSIGNED',
          'Removed ${vehicle.assignedDriverName} from ${vehicle.plateNumber}');
    });
  }

  static const _unassignedVehicle = {
    'fleetVehicleId': '',
    'vehicleNumber': '',
    'vehicleModel': '',
  };

  Future<DocumentSnapshot<Map<String, dynamic>>?> _readOtherDriver(
    Transaction tx,
    FleetVehicle vehicle,
    String newDriver,
  ) async {
    final previous = vehicle.assignedDriverUid;
    return previous.isEmpty || previous == newDriver
        ? null
        : await tx.get(_users.doc(previous));
  }

  Future<FleetVehicle> _readVehicle(
    Transaction tx,
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    final data = (await tx.get(ref)).data();
    if (data == null) throw StateError('Vehicle no longer exists.');
    return FleetVehicle.fromMap(ref.id, data);
  }

  Future<void> addMaintenanceLog(FleetMaintenanceLog log) async {
    if (!log.cost.isFinite || log.cost < 0) {
      throw ArgumentError('Enter a non-negative maintenance cost.');
    }
    final ref = _vehicles.doc(log.vehicleId);
    final logRef = _maintenance.doc();
    await _db.runTransaction((tx) async {
      final vehicle = await _readVehicle(tx, ref);
      if (vehicle.isInTransit) {
        throw StateError('End transit before logging maintenance.');
      }
      tx.set(logRef, {...log.toMap(), 'vehiclePlate': vehicle.plateNumber});
      tx.update(ref, {
        'status': 'maintenance',
        'lastMaintenanceDate': log.servicedAt.toIso8601String(),
        'lastUpdated': DateTime.now().toIso8601String(),
      });
      _audit.recordInTransaction(tx, 'FLEET_MAINTENANCE_RECORDED',
          '${log.serviceType} for ${vehicle.plateNumber}');
    });
  }

  Stream<List<FleetMaintenanceLog>> watchMaintenanceLogs() =>
      _maintenance.snapshots().map((snapshot) => snapshot.docs
          .map((doc) => FleetMaintenanceLog.fromMap(doc.id, doc.data()))
          .toList()
        ..sort((a, b) => b.servicedAt.compareTo(a.servicedAt)));

  Future<void> issueDriverPenalty({
    required String driverUid,
    required String driverName,
    required String reason,
    double salaryDeduction = 0,
  }) async {
    if (driverUid.isEmpty ||
        reason.trim().isEmpty ||
        !salaryDeduction.isFinite ||
        salaryDeduction < 0) {
      throw ArgumentError(
          'Enter a driver, a reason and a non-negative deduction.');
    }
    final details = salaryDeduction > 0
        ? '$reason (Recorded deduction: PKR ${salaryDeduction.toStringAsFixed(0)})'
        : reason;
    await _demerits.issueDemeritPoints(
      userId: driverUid,
      reason: details,
      issuedBy: 'ADMIN_FLEET_MONITOR',
      recordAudit: (tx) => _audit.recordInTransaction(
        tx,
        'FLEET_DRIVER_PENALTY',
        '$driverName: $details',
      ),
    );
  }
}
