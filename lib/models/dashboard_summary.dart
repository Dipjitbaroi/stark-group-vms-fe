import 'maintenance_record.dart';
import 'vehicle_document.dart';

/// Model representing high-level dashboard and fleet KPI summary statistics.
class DashboardSummary {
  final int totalVehicles;
  final int activeVehicles;
  final int maintenanceVehicles;
  final int inactiveVehicles;

  final int totalDrivers;
  final int activeDrivers;
  final int assignedDrivers;
  final int unassignedDrivers;

  final int totalDocuments;
  final int expiredDocumentsCount;
  final int expiringSoonDocumentsCount;
  final int validDocumentsCount;

  final int totalMaintenanceJobs;
  final int completedMaintenanceCount;
  final int inProgressMaintenanceCount;
  final int scheduledMaintenanceCount;
  final double totalMaintenanceCost;

  final List<MaintenanceRecord> recentMaintenance;
  final List<VehicleDocument> urgentDocuments;

  const DashboardSummary({
    this.totalVehicles = 0,
    this.activeVehicles = 0,
    this.maintenanceVehicles = 0,
    this.inactiveVehicles = 0,
    this.totalDrivers = 0,
    this.activeDrivers = 0,
    this.assignedDrivers = 0,
    this.unassignedDrivers = 0,
    this.totalDocuments = 0,
    this.expiredDocumentsCount = 0,
    this.expiringSoonDocumentsCount = 0,
    this.validDocumentsCount = 0,
    this.totalMaintenanceJobs = 0,
    this.completedMaintenanceCount = 0,
    this.inProgressMaintenanceCount = 0,
    this.scheduledMaintenanceCount = 0,
    this.totalMaintenanceCost = 0.0,
    this.recentMaintenance = const [],
    this.urgentDocuments = const [],
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v is num) ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);
    double toDouble(dynamic v) => (v is num) ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? 0.0);

    List<MaintenanceRecord> recents = [];
    if (json['recentMaintenance'] is List) {
      recents = (json['recentMaintenance'] as List)
          .map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    List<VehicleDocument> urgents = [];
    if (json['urgentDocuments'] is List) {
      urgents = (json['urgentDocuments'] as List)
          .map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    return DashboardSummary(
      totalVehicles: toInt(json['totalVehicles']),
      activeVehicles: toInt(json['activeVehicles']),
      maintenanceVehicles: toInt(json['maintenanceVehicles']),
      inactiveVehicles: toInt(json['inactiveVehicles']),
      totalDrivers: toInt(json['totalDrivers']),
      activeDrivers: toInt(json['activeDrivers']),
      assignedDrivers: toInt(json['assignedDrivers']),
      unassignedDrivers: toInt(json['unassignedDrivers']),
      totalDocuments: toInt(json['totalDocuments']),
      expiredDocumentsCount: toInt(json['expiredDocumentsCount']),
      expiringSoonDocumentsCount: toInt(json['expiringSoonDocumentsCount']),
      validDocumentsCount: toInt(json['validDocumentsCount']),
      totalMaintenanceJobs: toInt(json['totalMaintenanceJobs']),
      completedMaintenanceCount: toInt(json['completedMaintenanceCount']),
      inProgressMaintenanceCount: toInt(json['inProgressMaintenanceCount']),
      scheduledMaintenanceCount: toInt(json['scheduledMaintenanceCount']),
      totalMaintenanceCost: toDouble(json['totalMaintenanceCost']),
      recentMaintenance: recents,
      urgentDocuments: urgents,
    );
  }
}
