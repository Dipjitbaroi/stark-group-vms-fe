/// Model representing a Driver in Stark Group VMS.
class Driver {
  final String id;
  final String name;
  final String licenseNumber;
  final DateTime? licenseRenewDate;
  final DateTime? licenseExpiryDate;
  final String? documentUrl;
  final String phone;
  final String? email;
  final String status; // 'ACTIVE', 'INACTIVE', 'ON_LEAVE'
  final String? assignedVehicleId;
  final String? assignedVehicleNumber;
  final DateTime createdAt;

  const Driver({
    required this.id,
    required this.name,
    required this.licenseNumber,
    this.licenseRenewDate,
    this.licenseExpiryDate,
    this.documentUrl,
    required this.phone,
    this.email,
    required this.status,
    this.assignedVehicleId,
    this.assignedVehicleNumber,
    required this.createdAt,
  });

  DateTime? get licenseIssueDate => licenseRenewDate;

  bool get isActive => status.toUpperCase() == 'ACTIVE';
  bool get hasAssignedVehicle => assignedVehicleNumber != null && assignedVehicleNumber!.isNotEmpty;

  bool get isLicenseExpired {
    if (licenseExpiryDate == null) return false;
    return licenseExpiryDate!.isBefore(DateTime.now());
  }

  bool get isLicenseExpiringSoon {
    if (licenseExpiryDate == null) return false;
    final now = DateTime.now();
    return !isLicenseExpired && licenseExpiryDate!.isBefore(now.add(const Duration(days: 30)));
  }

  factory Driver.fromJson(Map<String, dynamic> json) {
    DateTime? renew;
    if (json['licenseRenewDate'] != null) {
      renew = DateTime.tryParse(json['licenseRenewDate'].toString());
    } else if (json['licenseIssueDate'] != null) {
      renew = DateTime.tryParse(json['licenseIssueDate'].toString());
    }

    DateTime? expiry;
    if (json['licenseExpiryDate'] != null) {
      expiry = DateTime.tryParse(json['licenseExpiryDate'].toString());
    }

    return Driver(
      id: json['id'] != null ? json['id'].toString() : '',
      name: json['name'] as String? ?? '',
      licenseNumber: json['licenseNumber'] as String? ?? '',
      licenseRenewDate: renew,
      licenseExpiryDate: expiry,
      documentUrl: json['documentUrl'] as String?,
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      status: json['status'] as String? ?? 'ACTIVE',
      assignedVehicleId: json['assignedVehicleId']?.toString(),
      assignedVehicleNumber: json['assignedVehicleNumber'] as String?,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'licenseNumber': licenseNumber,
      'licenseRenewDate': licenseRenewDate?.toIso8601String().substring(0, 10),
      'licenseExpiryDate': licenseExpiryDate?.toIso8601String().substring(0, 10),
      'documentUrl': documentUrl,
      'phone': phone,
      'email': email,
      'status': status,
      if (assignedVehicleId != null && assignedVehicleId!.isNotEmpty) 'assignedVehicleId': int.tryParse(assignedVehicleId!),
    };
  }

  Driver copyWith({
    String? id,
    String? name,
    String? licenseNumber,
    DateTime? licenseRenewDate,
    DateTime? licenseExpiryDate,
    String? documentUrl,
    String? phone,
    String? email,
    String? status,
    String? assignedVehicleId,
    String? assignedVehicleNumber,
    DateTime? createdAt,
  }) {
    return Driver(
      id: id ?? this.id,
      name: name ?? this.name,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      licenseRenewDate: licenseRenewDate ?? this.licenseRenewDate,
      licenseExpiryDate: licenseExpiryDate ?? this.licenseExpiryDate,
      documentUrl: documentUrl ?? this.documentUrl,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      status: status ?? this.status,
      assignedVehicleId: assignedVehicleId ?? this.assignedVehicleId,
      assignedVehicleNumber: assignedVehicleNumber ?? this.assignedVehicleNumber,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static const List<String> standardStatuses = [
    'ACTIVE',
    'INACTIVE',
    'ON_LEAVE',
  ];
}
