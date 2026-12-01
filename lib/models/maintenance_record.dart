/// Model representing a Vehicle Maintenance Record in Stark Group VMS.
class MaintenanceRecord {
  final String id;
  final String vehicleId;
  final String? vehicleNumber;
  final DateTime serviceDate;
  final String maintenanceType;
  final double cost;
  final String workshopVendor;
  final String? notes;
  final String status; // 'SCHEDULED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED'
  final DateTime createdAt;

  const MaintenanceRecord({
    required this.id,
    required this.vehicleId,
    this.vehicleNumber,
    required this.serviceDate,
    required this.maintenanceType,
    required this.cost,
    required this.workshopVendor,
    this.notes,
    this.status = 'COMPLETED',
    required this.createdAt,
  });

  bool get isCompleted => status.toUpperCase() == 'COMPLETED';
  bool get isInProgress => status.toUpperCase() == 'IN_PROGRESS';
  bool get isScheduled => status.toUpperCase() == 'SCHEDULED';

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) {
    DateTime sDate = DateTime.now();
    if (json['serviceDate'] != null) {
      sDate = DateTime.tryParse(json['serviceDate'].toString()) ?? DateTime.now();
    }

    double costVal = 0.0;
    if (json['cost'] != null) {
      costVal = (json['cost'] is num) ? (json['cost'] as num).toDouble() : (double.tryParse(json['cost'].toString()) ?? 0.0);
    }

    return MaintenanceRecord(
      id: json['id'] != null ? json['id'].toString() : '',
      vehicleId: json['vehicleId'] != null ? json['vehicleId'].toString() : '',
      vehicleNumber: json['vehicleNumber'] as String?,
      serviceDate: sDate,
      maintenanceType: json['maintenanceType'] as String? ?? 'General Service',
      cost: costVal,
      workshopVendor: json['workshopVendor'] as String? ?? '',
      notes: json['notes'] as String?,
      status: json['status'] as String? ?? 'COMPLETED',
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'serviceDate': serviceDate.toIso8601String().substring(0, 10),
      'maintenanceType': maintenanceType,
      'cost': cost,
      'workshopVendor': workshopVendor,
      'notes': notes,
      'status': status,
    };
  }

  static const List<String> standardTypes = [
    'Scheduled Service',
    'Engine Diagnostics',
    'Brake Inspection & Replacement',
    'Oil & Filter Change',
    'Tire Rotation & Replacement',
    'Suspension & Alignment',
    'Accident Repair',
    'Battery & Electrical System',
  ];

  static const List<String> standardStatuses = [
    'COMPLETED',
    'IN_PROGRESS',
    'SCHEDULED',
    'CANCELLED',
  ];
}
