import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/vehicle.dart';
import 'api_config.dart';
import 'api_exception.dart';

/// Network response wrapper for paginated vehicles from backend Spring PageResponse
class PaginatedVehicleResponse {
  final List<Vehicle> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;

  const PaginatedVehicleResponse({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
  });

  factory PaginatedVehicleResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['content'] as List? ?? [])
        .map((e) => Vehicle.fromJson(e as Map<String, dynamic>))
        .toList();
    final totalElems = json['totalElements'] is int
        ? json['totalElements'] as int
        : int.tryParse(json['totalElements']?.toString() ?? '0') ?? 0;
    final totPages = json['totalPages'] is int
        ? json['totalPages'] as int
        : int.tryParse(json['totalPages']?.toString() ?? '1') ?? 1;

    return PaginatedVehicleResponse(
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

class VehicleSummary {
  final int totalVehicles;
  final int activeVehicles;
  final int maintenanceVehicles;
  final int inactiveVehicles;

  const VehicleSummary({
    this.totalVehicles = 0,
    this.activeVehicles = 0,
    this.maintenanceVehicles = 0,
    this.inactiveVehicles = 0,
  });

  factory VehicleSummary.fromJson(Map<String, dynamic> json) {
    return VehicleSummary(
      totalVehicles: (json['totalVehicles'] as num?)?.toInt() ?? 0,
      activeVehicles: (json['activeVehicles'] as num?)?.toInt() ?? 0,
      maintenanceVehicles: (json['maintenanceVehicles'] as num?)?.toInt() ?? 0,
      inactiveVehicles: (json['inactiveVehicles'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Network service for Vehicle domain REST endpoints.
class VehicleApiService {
  final http.Client _client;

  VehicleApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Server-side paginated, filtered, searched and sorted vehicles: GET /api/vehicles?page=...
  Future<PaginatedVehicleResponse> getVehiclesPaginated({
    String? search,
    String? status,
    String? company,
    String? type,
    String? driverId,
    int page = 0,
    int size = 10,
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
    if (company != null && company.isNotEmpty && company.toLowerCase() != 'all') queryParams['company'] = company;
    if (type != null && type.isNotEmpty && type.toLowerCase() != 'all') queryParams['type'] = type;
    if (driverId != null && driverId.isNotEmpty) queryParams['driverId'] = driverId;

    final baseUri = ApiConfig.uri('vehicles');
    final url = baseUri.replace(queryParameters: queryParams);

    try {
      final response = await _client.get(
        url,
        headers: ApiConfig.headers(token),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return PaginatedVehicleResponse.fromJson(decoded);
        } else if (decoded is List) {
          final list = decoded.map((e) => Vehicle.fromJson(e as Map<String, dynamic>)).toList();
          return PaginatedVehicleResponse(
            content: list,
            page: 0,
            size: list.length,
            totalElements: list.length,
            totalPages: 1,
            first: true,
            last: true,
          );
        }
      }

      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Failed to connect to VMS backend server.',
      );
    }
  }

  /// Fetch all vehicles: GET /api/vehicles with optional query params (search, status, company, type, driverId)
  Future<List<Vehicle>> getAllVehicles({
    String? search,
    String? status,
    String? company,
    String? type,
    String? driverId,
    String? token,
  }) async {
    final queryParams = <String, String>{};
    if (search != null && search.trim().isNotEmpty) queryParams['search'] = search.trim();
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') queryParams['status'] = status;
    if (company != null && company.isNotEmpty && company.toLowerCase() != 'all') queryParams['company'] = company;
    if (type != null && type.isNotEmpty && type.toLowerCase() != 'all') queryParams['type'] = type;
    if (driverId != null && driverId.isNotEmpty) queryParams['driverId'] = driverId;

    final baseUri = ApiConfig.uri('vehicles');
    final url = queryParams.isEmpty
        ? baseUri
        : baseUri.replace(queryParameters: queryParams);

    try {
      final response = await _client.get(
        url,
        headers: ApiConfig.headers(token),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => Vehicle.fromJson(e as Map<String, dynamic>)).toList();
        } else if (decoded is Map && decoded['content'] is List) {
          return (decoded['content'] as List).map((e) => Vehicle.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      }

      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Failed to connect to VMS backend server. Please check that the server is running.',
      );
    }
  }

  /// Get single vehicle: GET /api/vehicles/{id}
  Future<Vehicle> getVehicleById(String id, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$id');
    try {
      final response = await _client.get(
        url,
        headers: ApiConfig.headers(token),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }

      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Failed to connect to VMS backend server.',
      );
    }
  }

  /// Register new vehicle: POST /api/vehicles
  Future<Vehicle> createVehicle(Vehicle vehicle, {String? token}) async {
    final url = ApiConfig.uri('vehicles');
    final payload = jsonEncode(vehicle.toJson());

    try {
      final response = await _client.post(
        url,
        headers: ApiConfig.headers(token),
        body: payload,
      );

      if (response.statusCode == 201 || (response.statusCode >= 200 && response.statusCode < 300)) {
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }

      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Network error communicating with VMS server during registration.',
      );
    }
  }

  /// Update vehicle: PUT /api/vehicles/{id}
  Future<Vehicle> updateVehicle(String id, Vehicle vehicle, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$id');
    final payload = jsonEncode(vehicle.toJson());

    try {
      final response = await _client.put(
        url,
        headers: ApiConfig.headers(token),
        body: payload,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }

      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Network error communicating with VMS server during update.',
      );
    }
  }

  /// Assign driver to vehicle: PUT /api/vehicles/{id}/assign-driver/{driverId}
  Future<Vehicle> assignDriver(String vehicleId, String driverId, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$vehicleId/assign-driver/$driverId');

    try {
      final response = await _client.put(
        url,
        headers: ApiConfig.headers(token),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }

      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Network error communicating with VMS server during driver assignment.',
      );
    }
  }

  /// Unassign driver from vehicle: DELETE /api/vehicles/{id}/assign-driver
  Future<Vehicle> unassignDriver(String vehicleId, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$vehicleId/assign-driver');

    try {
      final response = await _client.delete(
        url,
        headers: ApiConfig.headers(token),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }

      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Network error communicating with VMS server during driver unassignment.',
      );
    }
  }

  /// Delete vehicle: DELETE /api/vehicles/{id}
  Future<void> deleteVehicle(String id, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$id');

    try {
      final response = await _client.delete(
        url,
        headers: ApiConfig.headers(token),
      );

      if (response.statusCode == 204 || (response.statusCode >= 200 && response.statusCode < 300)) {
        return;
      }

      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Network error communicating with VMS server during deletion.',
      );
    }
  }

  /// Fetch fleet-wide vehicle counts from dedicated summary endpoint: GET /api/vehicles/summary
  Future<VehicleSummary> getVehicleSummary({String? token}) async {
    final url = ApiConfig.uri('vehicles/summary');
    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return VehicleSummary.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch vehicle summary.');
    }
  }
}
