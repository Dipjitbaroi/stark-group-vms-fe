import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/maintenance_record.dart';
import 'api_config.dart';
import 'api_exception.dart';

class MaintenanceApiService {
  final http.Client _client;

  MaintenanceApiService({http.Client? client}) : _client = client ?? http.Client();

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
}
