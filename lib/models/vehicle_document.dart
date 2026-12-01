/// Model representing a Vehicle Document in Stark Group VMS.
class VehicleDocument {
  final String id;
  final String vehicleId;
  final String? vehicleNumber;
  final String documentType; // 'REGISTRATION', 'TAX_TOKEN', 'INSURANCE', 'FITNESS_CERTIFICATE', 'OTHER'
  final String? documentNumber;
  final String fileUrl;
  final String? publicId;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final DateTime? renewDate;
  final String? notes;
  final String expiryStatus; // 'VALID', 'EXPIRING_SOON', 'EXPIRED'
  final int? daysUntilExpiry;
  final DateTime createdAt;

  const VehicleDocument({
    required this.id,
    required this.vehicleId,
    this.vehicleNumber,
    required this.documentType,
    this.documentNumber,
    required this.fileUrl,
    this.publicId,
    this.issueDate,
    this.expiryDate,
    this.renewDate,
    this.notes,
    this.expiryStatus = 'VALID',
    this.daysUntilExpiry,
    required this.createdAt,
  });

  bool get isPermanentRegistration => documentType == 'REGISTRATION';
  bool get requiresRenewAndExpiry => documentType == 'TAX_TOKEN' || documentType == 'INSURANCE' || documentType == 'FITNESS_CERTIFICATE';

  bool get isExpired => isPermanentRegistration ? false : expiryStatus == 'EXPIRED';
  bool get isExpiringSoon => isPermanentRegistration ? false : expiryStatus == 'EXPIRING_SOON';
  bool get isValid => isPermanentRegistration ? true : expiryStatus == 'VALID';

  factory VehicleDocument.fromJson(Map<String, dynamic> json) {
    DateTime? issue;
    if (json['issueDate'] != null) {
      issue = DateTime.tryParse(json['issueDate'].toString());
    }
    DateTime? expiry;
    if (json['expiryDate'] != null) {
      expiry = DateTime.tryParse(json['expiryDate'].toString());
    }
    DateTime? renew;
    if (json['renewDate'] != null) {
      renew = DateTime.tryParse(json['renewDate'].toString());
    }

    return VehicleDocument(
      id: json['id'] != null ? json['id'].toString() : '',
      vehicleId: json['vehicleId'] != null ? json['vehicleId'].toString() : '',
      vehicleNumber: json['vehicleNumber'] as String?,
      documentType: json['documentType'] as String? ?? 'OTHER',
      documentNumber: json['documentNumber'] as String?,
      fileUrl: json['fileUrl'] as String? ?? '',
      publicId: json['publicId'] as String?,
      issueDate: issue,
      expiryDate: expiry,
      renewDate: renew,
      notes: json['notes'] as String?,
      expiryStatus: json['expiryStatus'] as String? ?? 'VALID',
      daysUntilExpiry: json['daysUntilExpiry'] is num ? (json['daysUntilExpiry'] as num).toInt() : null,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'documentType': documentType,
      'documentNumber': documentNumber,
      'fileUrl': fileUrl,
      'publicId': publicId,
      'issueDate': issueDate?.toIso8601String().substring(0, 10),
      'expiryDate': expiryDate?.toIso8601String().substring(0, 10),
      'renewDate': renewDate?.toIso8601String().substring(0, 10),
      'notes': notes,
    };
  }

  static const List<String> standardTypes = [
    'REGISTRATION',
    'TAX_TOKEN',
    'INSURANCE',
    'FITNESS_CERTIFICATE',
    'OTHER',
  ];

  static String formatDocumentType(String type) {
    switch (type.toUpperCase()) {
      case 'REGISTRATION':
        return 'Registration Certificate';
      case 'TAX_TOKEN':
        return 'Tax Token';
      case 'INSURANCE':
        return 'Commercial Insurance';
      case 'FITNESS_CERTIFICATE':
        return 'Fitness Certificate';
      default:
        return 'General Document';
    }
  }
}
