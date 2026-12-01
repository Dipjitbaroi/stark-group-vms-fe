import 'driver.dart';
import 'maintenance_record.dart';
import 'vehicle_document.dart';

class MonthlyMaintenanceStat {
  final String monthKey;
  final String monthLabel;
  final int jobCount;
  final double totalCost;
  final int completedCount;
  final int inProgressCount;
  final int scheduledCount;

  const MonthlyMaintenanceStat({
    required this.monthKey,
    required this.monthLabel,
    this.jobCount = 0,
    this.totalCost = 0.0,
    this.completedCount = 0,
    this.inProgressCount = 0,
    this.scheduledCount = 0,
  });

  factory MonthlyMaintenanceStat.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v is num) ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);
    double toDouble(dynamic v) => (v is num) ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? 0.0);
    return MonthlyMaintenanceStat(
      monthKey: json['monthKey']?.toString() ?? '',
      monthLabel: json['monthLabel']?.toString() ?? '',
      jobCount: toInt(json['jobCount']),
      totalCost: toDouble(json['totalCost']),
      completedCount: toInt(json['completedCount']),
      inProgressCount: toInt(json['inProgressCount']),
      scheduledCount: toInt(json['scheduledCount']),
    );
  }
}

class CategoryBreakdownItem {
  final String label;
  final int total;
  final int active;
  final int maintenance;
  final int inactive;

  const CategoryBreakdownItem({
    required this.label,
    this.total = 0,
    this.active = 0,
    this.maintenance = 0,
    this.inactive = 0,
  });

  factory CategoryBreakdownItem.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v is num) ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);
    return CategoryBreakdownItem(
      label: json['label']?.toString() ?? 'Unknown',
      total: toInt(json['total']),
      active: toInt(json['active']),
      maintenance: toInt(json['maintenance']),
      inactive: toInt(json['inactive']),
    );
  }
}

class DocumentTypeBreakdownItem {
  final String documentType;
  final int total;
  final int valid;
  final int expiringSoon;
  final int expired;
  final int permanent;

  const DocumentTypeBreakdownItem({
    required this.documentType,
    this.total = 0,
    this.valid = 0,
    this.expiringSoon = 0,
    this.expired = 0,
    this.permanent = 0,
  });

  factory DocumentTypeBreakdownItem.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v is num) ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);
    return DocumentTypeBreakdownItem(
      documentType: json['documentType']?.toString() ?? 'OTHER',
      total: toInt(json['total']),
      valid: toInt(json['valid']),
      expiringSoon: toInt(json['expiringSoon']),
      expired: toInt(json['expired']),
      permanent: toInt(json['permanent']),
    );
  }
}

class VehicleCostStat {
  final String vehicleId;
  final String vehicleNumber;
  final String brandModel;
  final String company;
  final int jobCount;
  final double totalCost;

  const VehicleCostStat({
    required this.vehicleId,
    required this.vehicleNumber,
    required this.brandModel,
    required this.company,
    this.jobCount = 0,
    this.totalCost = 0.0,
  });

  factory VehicleCostStat.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v is num) ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);
    double toDouble(dynamic v) => (v is num) ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? 0.0);
    return VehicleCostStat(
      vehicleId: json['vehicleId']?.toString() ?? '',
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      brandModel: json['brandModel']?.toString() ?? '',
      company: json['company']?.toString() ?? '',
      jobCount: toInt(json['jobCount']),
      totalCost: toDouble(json['totalCost']),
    );
  }
}

class CategoryCostBreakdownItem {
  final String label;
  final int count;
  final double totalCost;

  const CategoryCostBreakdownItem({
    required this.label,
    this.count = 0,
    this.totalCost = 0.0,
  });

  factory CategoryCostBreakdownItem.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v is num) ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);
    double toDouble(dynamic v) => (v is num) ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? 0.0);
    return CategoryCostBreakdownItem(
      label: json['label']?.toString() ?? '',
      count: toInt(json['count']),
      totalCost: toDouble(json['totalCost']),
    );
  }
}

/// Model representing comprehensive dynamic dashboard KPIs, chart analytics, and tables.
class DashboardSummary {
  final int totalVehicles;
  final int activeVehicles;
  final int maintenanceVehicles;
  final int inactiveVehicles;

  final int totalDrivers;
  final int activeDrivers;
  final int assignedDrivers;
  final int unassignedDrivers;
  final int expiredDriverLicensesCount;
  final int expiringSoonDriverLicensesCount;

  final int totalDocuments;
  final int expiredDocumentsCount;
  final int expiringSoonDocumentsCount;
  final int validDocumentsCount;
  final int permanentDocumentsCount;

  final int totalMaintenanceJobs;
  final int completedMaintenanceCount;
  final int inProgressMaintenanceCount;
  final int scheduledMaintenanceCount;
  final double totalMaintenanceCost;
  final double averageMaintenanceCost;

  final List<MonthlyMaintenanceStat> monthlyMaintenanceStats;
  final List<CategoryBreakdownItem> vehiclesByCompany;
  final List<CategoryBreakdownItem> vehiclesByType;
  final List<DocumentTypeBreakdownItem> documentsByType;
  final List<VehicleCostStat> topMaintenanceVehicles;
  final List<CategoryCostBreakdownItem> maintenanceByType;

  final List<MaintenanceRecord> recentMaintenance;
  final List<VehicleDocument> urgentDocuments;
  final List<Driver> expiringDrivers;

  const DashboardSummary({
    this.totalVehicles = 0,
    this.activeVehicles = 0,
    this.maintenanceVehicles = 0,
    this.inactiveVehicles = 0,
    this.totalDrivers = 0,
    this.activeDrivers = 0,
    this.assignedDrivers = 0,
    this.unassignedDrivers = 0,
    this.expiredDriverLicensesCount = 0,
    this.expiringSoonDriverLicensesCount = 0,
    this.totalDocuments = 0,
    this.expiredDocumentsCount = 0,
    this.expiringSoonDocumentsCount = 0,
    this.validDocumentsCount = 0,
    this.permanentDocumentsCount = 0,
    this.totalMaintenanceJobs = 0,
    this.completedMaintenanceCount = 0,
    this.inProgressMaintenanceCount = 0,
    this.scheduledMaintenanceCount = 0,
    this.totalMaintenanceCost = 0.0,
    this.averageMaintenanceCost = 0.0,
    this.monthlyMaintenanceStats = const [],
    this.vehiclesByCompany = const [],
    this.vehiclesByType = const [],
    this.documentsByType = const [],
    this.topMaintenanceVehicles = const [],
    this.maintenanceByType = const [],
    this.recentMaintenance = const [],
    this.urgentDocuments = const [],
    this.expiringDrivers = const [],
  });

  double get fleetAvailabilityRate =>
      totalVehicles > 0 ? (activeVehicles / totalVehicles) * 100.0 : 0.0;

  double get documentComplianceRate {
    if (totalDocuments == 0) return 100.0;
    final compliant = validDocumentsCount + permanentDocumentsCount;
    return (compliant / totalDocuments) * 100.0;
  }

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v is num) ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);
    double toDouble(dynamic v) => (v is num) ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? 0.0);

    List<T> parseList<T>(dynamic raw, T Function(Map<String, dynamic>) mapper) {
      if (raw is! List) return [];
      return raw.whereType<Map<String, dynamic>>().map(mapper).toList();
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
      expiredDriverLicensesCount: toInt(json['expiredDriverLicensesCount']),
      expiringSoonDriverLicensesCount: toInt(json['expiringSoonDriverLicensesCount']),
      totalDocuments: toInt(json['totalDocuments']),
      expiredDocumentsCount: toInt(json['expiredDocumentsCount']),
      expiringSoonDocumentsCount: toInt(json['expiringSoonDocumentsCount']),
      validDocumentsCount: toInt(json['validDocumentsCount']),
      permanentDocumentsCount: toInt(json['permanentDocumentsCount']),
      totalMaintenanceJobs: toInt(json['totalMaintenanceJobs']),
      completedMaintenanceCount: toInt(json['completedMaintenanceCount']),
      inProgressMaintenanceCount: toInt(json['inProgressMaintenanceCount']),
      scheduledMaintenanceCount: toInt(json['scheduledMaintenanceCount']),
      totalMaintenanceCost: toDouble(json['totalMaintenanceCost']),
      averageMaintenanceCost: toDouble(json['averageMaintenanceCost']),
      monthlyMaintenanceStats: parseList(json['monthlyMaintenanceStats'], MonthlyMaintenanceStat.fromJson),
      vehiclesByCompany: parseList(json['vehiclesByCompany'], CategoryBreakdownItem.fromJson),
      vehiclesByType: parseList(json['vehiclesByType'], CategoryBreakdownItem.fromJson),
      documentsByType: parseList(json['documentsByType'], DocumentTypeBreakdownItem.fromJson),
      topMaintenanceVehicles: parseList(json['topMaintenanceVehicles'], VehicleCostStat.fromJson),
      maintenanceByType: parseList(json['maintenanceByType'], CategoryCostBreakdownItem.fromJson),
      recentMaintenance: parseList(json['recentMaintenance'], MaintenanceRecord.fromJson),
      urgentDocuments: parseList(json['urgentDocuments'], VehicleDocument.fromJson),
      expiringDrivers: parseList(json['expiringDrivers'], Driver.fromJson),
    );
  }
}
