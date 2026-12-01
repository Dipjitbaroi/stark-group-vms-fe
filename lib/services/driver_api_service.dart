import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/driver.dart';
import 'api_config.dart';
import 'api_exception.dart';

class DriverApiService {
  final http.Client _client;

  DriverApiService({http.Client? client}) : _client = client ?? http.Client();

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

  Future<List<Driver>> getAvailableDrivers({String? token}) async {
    final url = ApiConfig.uri('drivers/available');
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

  Future<Driver> createDriver(Driver driver, {String? token}) async {
    final url = ApiConfig.uri('drivers');
    try {
      final response = await _client.post(
        url,
        headers: ApiConfig.headers(token),
        body: jsonEncode(driver.toJson()),
      );
      if (response.statusCode == 201 || (response.statusCode >= 200 && response.statusCode < 300)) {
        return Driver.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to create driver.');
    }
  }

  Future<Driver> updateDriver(String id, Driver driver, {String? token}) async {
    final url = ApiConfig.uri('drivers/$id');
    try {
      final response = await _client.put(
        url,
        headers: ApiConfig.headers(token),
        body: jsonEncode(driver.toJson()),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Driver.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to update driver.');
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
}
