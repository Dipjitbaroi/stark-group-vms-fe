import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/driver.dart';
import 'api_config.dart';
import 'api_exception.dart';

class PaginatedDriverResponse {
  final List<Driver> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;

  const PaginatedDriverResponse({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
  });

  factory PaginatedDriverResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['content'] as List? ?? [])
        .map((e) => Driver.fromJson(e as Map<String, dynamic>))
        .toList();
    final totalElems = json['totalElements'] is int
        ? json['totalElements'] as int
        : int.tryParse(json['totalElements']?.toString() ?? '0') ?? 0;
    final totPages = json['totalPages'] is int
        ? json['totalPages'] as int
        : int.tryParse(json['totalPages']?.toString() ?? '1') ?? 1;

    return PaginatedDriverResponse(
      content: list,
      page: json['page'] as int? ?? 0,
      size: json['size'] as int? ?? 10,
      totalElements: totalElems,
      totalPages: totPages > 0 ? totPages : 1,
      first: json['first'] as bool? ?? true,
      last: json['last'] as bool? ?? true,
    );
  }
}

class DriverSummary {
  final int totalDrivers;
  final int activeDrivers;
  final int assignedDrivers;
  final int unassignedDrivers;
  final int expiredLicenses;
  final int expiringSoonLicenses;

  const DriverSummary({
    this.totalDrivers = 0,
    this.activeDrivers = 0,
    this.assignedDrivers = 0,
    this.unassignedDrivers = 0,
    this.expiredLicenses = 0,
    this.expiringSoonLicenses = 0,
  });

  factory DriverSummary.fromJson(Map<String, dynamic> json) {
    return DriverSummary(
      totalDrivers: (json['totalDrivers'] as num?)?.toInt() ?? 0,
      activeDrivers: (json['activeDrivers'] as num?)?.toInt() ?? 0,
      assignedDrivers: (json['assignedDrivers'] as num?)?.toInt() ?? 0,
      unassignedDrivers: (json['unassignedDrivers'] as num?)?.toInt() ?? 0,
      expiredLicenses: (json['expiredLicenses'] as num?)?.toInt() ?? 0,
      expiringSoonLicenses: (json['expiringSoonLicenses'] as num?)?.toInt() ?? 0,
    );
  }
}

class DriverApiService {
  final http.Client _client;

  DriverApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<PaginatedDriverResponse> getDriversPaginated({
    String? search,
    String? status,
    int page = 0,
    int size = 8,
    String sortBy = 'id',
    String sortDir = 'desc',
    String? token,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'size': size.toString(),
      'sortBy': sortBy,
      'sortDir': sortDir,
    };
    if (search != null && search.trim().isNotEmpty) queryParams['search'] = search.trim();
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') queryParams['status'] = status;

    final baseUri = ApiConfig.uri('drivers');
    final url = baseUri.replace(queryParameters: queryParams);

    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return PaginatedDriverResponse.fromJson(decoded);
        }
        return const PaginatedDriverResponse(
          content: [],
          page: 0,
          size: 8,
          totalElements: 0,
          totalPages: 1,
          first: true,
          last: true,
        );
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to connect to VMS driver service.');
    }
  }

  Future<List<Driver>> getAllDrivers({String? search, String? status, String? token}) async {
    final queryParams = <String, String>{};
    if (search != null && search.trim().isNotEmpty) queryParams['search'] = search.trim();
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') queryParams['status'] = status;

    final baseUri = ApiConfig.uri('drivers');
    final url = queryParams.isEmpty ? baseUri : baseUri.replace(queryParameters: queryParams);

    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => Driver.fromJson(e as Map<String, dynamic>)).toList();
        } else if (decoded is Map && decoded['content'] is List) {
          return (decoded['content'] as List).map((e) => Driver.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to connect to VMS driver service.');
    }
  }

  Future<List<Driver>> getAvailableDrivers({String? search, String? token}) async {
    final baseUri = ApiConfig.uri('drivers/available');
    final url = (search != null && search.trim().isNotEmpty)
        ? baseUri.replace(queryParameters: {'search': search.trim()})
        : baseUri;
    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => Driver.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch available drivers.');
    }
  }

  Future<Driver> createDriver(
    Driver driver, {
    Uint8List? fileBytes,
    String? fileName,
    String? token,
  }) async {
    final url = ApiConfig.uri('drivers');
    try {
      if (fileBytes != null && fileBytes.isNotEmpty) {
        final request = http.MultipartRequest('POST', url);
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
        request.fields['name'] = driver.name;
        request.fields['licenseNumber'] = driver.licenseNumber;
        if (driver.licenseRenewDate != null) {
          request.fields['licenseRenewDate'] = driver.licenseRenewDate!.toIso8601String().substring(0, 10);
        }
        if (driver.licenseExpiryDate != null) {
          request.fields['licenseExpiryDate'] = driver.licenseExpiryDate!.toIso8601String().substring(0, 10);
        }
        request.fields['phone'] = driver.phone;
        if (driver.email != null && driver.email!.isNotEmpty) {
          request.fields['email'] = driver.email!;
        }
        request.fields['status'] = driver.status;
        if (driver.documentUrl != null && driver.documentUrl!.isNotEmpty) {
          request.fields['documentUrl'] = driver.documentUrl!;
        }
        if (driver.assignedVehicleId != null && driver.assignedVehicleId!.isNotEmpty) {
          request.fields['assignedVehicleId'] = driver.assignedVehicleId!;
        }

        final multipartFile = http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: fileName ?? 'driver_license.pdf',
        );
        request.files.add(multipartFile);

        final streamed = await request.send();
        final body = await streamed.stream.bytesToString();
        if (streamed.statusCode == 201 || (streamed.statusCode >= 200 && streamed.statusCode < 300)) {
          return Driver.fromJson(jsonDecode(body) as Map<String, dynamic>);
        }
        throw ApiException.fromResponse(streamed.statusCode, body);
      } else {
        final response = await _client.post(
          url,
          headers: ApiConfig.headers(token),
          body: jsonEncode(driver.toJson()),
        );
        if (response.statusCode == 201 || (response.statusCode >= 200 && response.statusCode < 300)) {
          return Driver.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
        }
        throw ApiException.fromResponse(response.statusCode, response.body);
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to create driver: $e');
    }
  }

  Future<Driver> updateDriver(
    String id,
    Driver driver, {
    Uint8List? fileBytes,
    String? fileName,
    String? token,
  }) async {
    final url = ApiConfig.uri('drivers/$id');
    try {
      if (fileBytes != null && fileBytes.isNotEmpty) {
        final request = http.MultipartRequest('PUT', url);
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
        request.fields['name'] = driver.name;
        request.fields['licenseNumber'] = driver.licenseNumber;
        if (driver.licenseRenewDate != null) {
          request.fields['licenseRenewDate'] = driver.licenseRenewDate!.toIso8601String().substring(0, 10);
        }
        if (driver.licenseExpiryDate != null) {
          request.fields['licenseExpiryDate'] = driver.licenseExpiryDate!.toIso8601String().substring(0, 10);
        }
        request.fields['phone'] = driver.phone;
        if (driver.email != null && driver.email!.isNotEmpty) {
          request.fields['email'] = driver.email!;
        }
        request.fields['status'] = driver.status;
        if (driver.documentUrl != null && driver.documentUrl!.isNotEmpty) {
          request.fields['documentUrl'] = driver.documentUrl!;
        }
        if (driver.assignedVehicleId != null && driver.assignedVehicleId!.isNotEmpty) {
          request.fields['assignedVehicleId'] = driver.assignedVehicleId!;
        }

        final multipartFile = http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: fileName ?? 'driver_license.pdf',
        );
        request.files.add(multipartFile);

        final streamed = await request.send();
        final body = await streamed.stream.bytesToString();
        if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
          return Driver.fromJson(jsonDecode(body) as Map<String, dynamic>);
        }
        throw ApiException.fromResponse(streamed.statusCode, body);
      } else {
        final response = await _client.put(
          url,
          headers: ApiConfig.headers(token),
          body: jsonEncode(driver.toJson()),
        );
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return Driver.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
        }
        throw ApiException.fromResponse(response.statusCode, response.body);
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to update driver: $e');
    }
  }

  Future<void> deleteDriver(String id, {String? token}) async {
    final url = ApiConfig.uri('drivers/$id');
    try {
      final response = await _client.delete(url, headers: ApiConfig.headers(token));
      if (response.statusCode == 204 || (response.statusCode >= 200 && response.statusCode < 300)) {
        return;
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to delete driver.');
    }
  }

  Future<Driver> removeDriverFile(String id, {String? token}) async {
    final url = ApiConfig.uri('drivers/$id/file');
    try {
      final response = await _client.delete(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Driver.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(statusCode: 0, message: 'Failed to remove driver attachment.');
    }
  }

  /// Fetch driver analytics summary from dedicated endpoint: GET /api/drivers/summary
  Future<DriverSummary> getDriverSummary({String? token}) async {
    final url = ApiConfig.uri('drivers/summary');
    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return DriverSummary.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch driver summary.');
    }
  }
}
