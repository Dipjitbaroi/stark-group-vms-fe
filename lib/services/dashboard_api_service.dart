import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/dashboard_summary.dart';
import 'api_config.dart';
import 'api_exception.dart';

class DashboardApiService {
  final http.Client _client;

  DashboardApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<DashboardSummary> getDashboardSummary({int months = 6, String? token}) async {
    final url = ApiConfig.uri('dashboard/summary').replace(
      queryParameters: {'months': months.toString()},
    );
    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return DashboardSummary.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch dashboard summary metrics.');
    }
  }
}
