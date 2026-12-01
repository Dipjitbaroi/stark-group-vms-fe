import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/maintenance_record.dart';
import 'api_config.dart';
import 'api_exception.dart';

class PaginatedMaintenanceResponse {
  final List<MaintenanceRecord> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;

  const PaginatedMaintenanceResponse({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
  });

  factory PaginatedMaintenanceResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['content'] as List? ?? [])
        .map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();
    final totalElems = json['totalElements'] is int
        ? json['totalElements'] as int
        : int.tryParse(json['totalElements']?.toString() ?? '0') ?? 0;
    final totPages = json['totalPages'] is int
        ? json['totalPages'] as int
        : int.tryParse(json['totalPages']?.toString() ?? '1') ?? 1;

    return PaginatedMaintenanceResponse(
      content: list,
      page: json['page'] as int? ?? 0,
      size: json['size'] as int? ?? 8,
      totalElements: totalElems,
      totalPages: totPages > 0 ? totPages : 1,
      first: json['first'] as bool? ?? true,
      last: json['last'] as bool? ?? true,
    );
  }
}

class MaintenanceSummary {
  final int totalJobs;
  final int completedJobs;
  final int inProgressJobs;
  final int scheduledJobs;
  final double totalCost;

  const MaintenanceSummary({
    this.totalJobs = 0,
    this.completedJobs = 0,
    this.inProgressJobs = 0,
    this.scheduledJobs = 0,
    this.totalCost = 0.0,
  });

  factory MaintenanceSummary.fromJson(Map<String, dynamic> json) {
    return MaintenanceSummary(
      totalJobs: (json['totalJobs'] as num?)?.toInt() ?? 0,
      completedJobs: (json['completedJobs'] as num?)?.toInt() ?? 0,
      inProgressJobs: (json['inProgressJobs'] as num?)?.toInt() ?? 0,
      scheduledJobs: (json['scheduledJobs'] as num?)?.toInt() ?? 0,
      totalCost: (json['totalCost'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class MaintenanceApiService {
  final http.Client _client;

  MaintenanceApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<PaginatedMaintenanceResponse> getRecordsPaginated({
    String? search,
    String? status,
    int page = 0,
    int size = 8,
    String sortBy = 'serviceDate',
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

    final baseUri = ApiConfig.uri('maintenance');
    final url = baseUri.replace(queryParameters: queryParams);

    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return PaginatedMaintenanceResponse.fromJson(decoded);
        }
        return const PaginatedMaintenanceResponse(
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
      throw ApiException(statusCode: 0, message: 'Failed to fetch maintenance records.');
    }
  }

  Future<List<MaintenanceRecord>> getRecordsByVehicle(String vehicleId, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$vehicleId/maintenance');
    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch vehicle maintenance history.');
    }
  }

  Future<List<MaintenanceRecord>> getAllRecords({String? search, String? status, String? token}) async {
    final queryParams = <String, String>{};
    if (search != null && search.trim().isNotEmpty) queryParams['search'] = search.trim();
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') queryParams['status'] = status;

    final baseUri = ApiConfig.uri('maintenance');
    final url = queryParams.isEmpty ? baseUri : baseUri.replace(queryParameters: queryParams);

    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>)).toList();
        } else if (decoded is Map && decoded['content'] is List) {
          return (decoded['content'] as List).map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch maintenance records.');
    }
  }

  Future<MaintenanceRecord> createRecord(String vehicleId, MaintenanceRecord record, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$vehicleId/maintenance');
    try {
      final response = await _client.post(
        url,
        headers: ApiConfig.headers(token),
        body: jsonEncode(record.toJson()),
      );
      if (response.statusCode == 201 || (response.statusCode >= 200 && response.statusCode < 300)) {
        return MaintenanceRecord.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to create maintenance record.');
    }
  }

  Future<MaintenanceRecord> updateRecord(String id, MaintenanceRecord record, {String? token}) async {
    final url = ApiConfig.uri('maintenance/$id');
    try {
      final response = await _client.put(
        url,
        headers: ApiConfig.headers(token),
        body: jsonEncode(record.toJson()),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return MaintenanceRecord.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to update maintenance record.');
    }
  }

  Future<void> deleteRecord(String id, {String? token}) async {
    final url = ApiConfig.uri('maintenance/$id');
    try {
      final response = await _client.delete(url, headers: ApiConfig.headers(token));
      if (response.statusCode == 204 || (response.statusCode >= 200 && response.statusCode < 300)) {
        return;
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to delete maintenance record.');
    }
  }

  /// Fetch maintenance statistics from dedicated endpoint: GET /api/maintenance/summary
  Future<MaintenanceSummary> getMaintenanceSummary({String? token}) async {
    final url = ApiConfig.uri('maintenance/summary');
    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return MaintenanceSummary.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch maintenance summary.');
    }
  }
}
