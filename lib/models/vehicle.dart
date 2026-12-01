/// Model representing a vehicle record in Stark Group VMS.
/// Contains core vehicle specs plus driver assignment and document/maintenance metrics.
class Vehicle {
  final String id;
  final String vehicleNumber;
  final String company;
  final String type;
  final String brand;
  final String model;
  final String status; // 'Active', 'Inactive', 'Maintenance'
  final String? driverId;
  final String? driverName;
  final String? driverPhone;
  final String? driverLicenseNumber;
  final int documentCount;
  final int maintenanceCount;
  final String overallDocumentStatus; // 'VALID', 'EXPIRING_SOON', 'EXPIRED', 'NO_DOCUMENTS'
  final DateTime createdAt;

  const Vehicle({
    required this.id,
    required this.vehicleNumber,
    required this.company,
    required this.type,
    required this.brand,
    required this.model,
    required this.status,
    this.driverId,
    this.driverName,
    this.driverPhone,
    this.driverLicenseNumber,
    this.documentCount = 0,
    this.maintenanceCount = 0,
    this.overallDocumentStatus = 'NO_DOCUMENTS',
    required this.createdAt,
  });

  bool get isActive => status.toLowerCase() == 'active';
  bool get isUnderMaintenance =>
      status.toLowerCase() == 'maintenance' || status.toLowerCase() == 'under maintenance';
  bool get isInactive => status.toLowerCase() == 'inactive';

  bool get hasDriver => driverName != null && driverName!.isNotEmpty;

  bool get isExpiredDocument => overallDocumentStatus == 'EXPIRED';
  bool get isExpiringSoonDocument => overallDocumentStatus == 'EXPIRING_SOON';

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'] != null ? json['id'].toString() : '',
      vehicleNumber: json['vehicleNumber'] as String? ?? '',
      company: json['company'] as String? ?? '',
      type: json['type'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      status: json['status'] as String? ?? 'Active',
      driverId: json['driverId']?.toString(),
      driverName: json['driverName'] as String?,
      driverPhone: json['driverPhone'] as String?,
      driverLicenseNumber: json['driverLicenseNumber'] as String?,
      documentCount: json['documentCount'] is num ? (json['documentCount'] as num).toInt() : 0,
      maintenanceCount: json['maintenanceCount'] is num ? (json['maintenanceCount'] as num).toInt() : 0,
      overallDocumentStatus: json['overallDocumentStatus'] as String? ?? 'NO_DOCUMENTS',
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'vehicleNumber': vehicleNumber,
      'company': company,
      'type': type,
      'brand': brand,
      'model': model,
      'status': status,
    };
    if (driverId != null && driverId!.isNotEmpty) {
      map['driverId'] = int.tryParse(driverId!) ?? driverId;
    }
    return map;
  }

  Vehicle copyWith({
    String? id,
    String? vehicleNumber,
    String? company,
    String? type,
    String? brand,
    String? model,
    String? status,
    String? driverId,
    String? driverName,
    String? driverPhone,
    String? driverLicenseNumber,
    int? documentCount,
    int? maintenanceCount,
    String? overallDocumentStatus,
    DateTime? createdAt,
  }) {
    return Vehicle(
      id: id ?? this.id,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      company: company ?? this.company,
      type: type ?? this.type,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      status: status ?? this.status,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      driverPhone: driverPhone ?? this.driverPhone,
      driverLicenseNumber: driverLicenseNumber ?? this.driverLicenseNumber,
      documentCount: documentCount ?? this.documentCount,
      maintenanceCount: maintenanceCount ?? this.maintenanceCount,
      overallDocumentStatus: overallDocumentStatus ?? this.overallDocumentStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Initial mock fleet data for offline / preview
  static List<Vehicle> get initialMockVehicles => [
        Vehicle(
          id: '1',
          vehicleNumber: 'STK-8421',
          company: 'Stark Logistics',
          type: 'Heavy Truck',
          brand: 'Volvo',
          model: 'FH16 750',
          status: 'Active',
          driverName: 'James Rhodes',
          documentCount: 2,
          maintenanceCount: 2,
          overallDocumentStatus: 'EXPIRING_SOON',
          createdAt: DateTime(2026, 1, 15),
        ),
        Vehicle(
          id: '2',
          vehicleNumber: 'STK-2104',
          company: 'Stark Industries',
          type: 'Cargo Van',
          brand: 'Mercedes-Benz',
          model: 'Sprinter 314',
          status: 'Active',
          driverName: 'Harold Hogan',
          documentCount: 1,
          overallDocumentStatus: 'VALID',
          createdAt: DateTime(2026, 2, 3),
        ),
        Vehicle(
          id: '3',
          vehicleNumber: 'STK-9055',
          company: 'Apex Fleet Corp',
          type: 'SUV',
          brand: 'Toyota',
          model: 'Land Cruiser 300',
          status: 'Maintenance',
          driverName: 'Sam Wilson',
          documentCount: 1,
          overallDocumentStatus: 'EXPIRED',
          maintenanceCount: 1,
          createdAt: DateTime(2026, 2, 20),
        ),
        Vehicle(
          id: '4',
          vehicleNumber: 'STK-3312',
          company: 'Stark Logistics',
          type: 'Pickup',
          brand: 'Ford',
          model: 'F-150 Lightning',
          status: 'Active',
          createdAt: DateTime(2026, 3, 1),
        ),
        Vehicle(
          id: '5',
          vehicleNumber: 'STK-5520',
          company: 'Apex Fleet Corp',
          type: 'Sedan',
          brand: 'Tesla',
          model: 'Model 3 Performance',
          status: 'Inactive',
          createdAt: DateTime(2026, 3, 12),
        ),
      ];

  static const List<String> standardTypes = [
    'Heavy Truck',
    'Cargo Van',
    'SUV',
    'Pickup',
    'Sedan',
    'Delivery Truck',
    'Heavy Hauler',
    'Electric Fleet',
  ];

  static const List<String> standardCompanies = [
    'Stark Logistics',
    'Stark Industries',
    'Apex Fleet Corp',
    'Global Transit Ltd',
  ];

  static const List<String> standardStatuses = [
    'Active',
    'Inactive',
    'Maintenance',
  ];
}
