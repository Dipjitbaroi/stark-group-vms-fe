import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/vehicle_document.dart';
import 'api_config.dart';
import 'api_exception.dart';

class DocumentApiService {
  final http.Client _client;

  DocumentApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<VehicleDocument>> getDocumentsByVehicle(String vehicleId, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$vehicleId/documents');
    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch vehicle documents.');
    }
  }

  Future<List<VehicleDocument>> getAllDocuments({String? token}) async {
    final url = ApiConfig.uri('documents');
    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch fleet documents.');
    }
  }

  Future<VehicleDocument> uploadDocument({
    required String vehicleId,
    required String documentType,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    DateTime? renewDate,
    String? notes,
    String? fileUrl,
    Uint8List? fileBytes,
    String? fileName,
    String? token,
  }) async {
    final url = ApiConfig.uri('vehicles/$vehicleId/documents');

    if (fileBytes != null && fileBytes.isNotEmpty) {
      // Multipart upload with storage integration on backend
      final request = http.MultipartRequest('POST', url);
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields['documentType'] = documentType;
      if (documentNumber != null && documentNumber.isNotEmpty) request.fields['documentNumber'] = documentNumber;
      if (issueDate != null) request.fields['issueDate'] = issueDate.toIso8601String().substring(0, 10);
      if (expiryDate != null) request.fields['expiryDate'] = expiryDate.toIso8601String().substring(0, 10);
      if (renewDate != null) request.fields['renewDate'] = renewDate.toIso8601String().substring(0, 10);
      if (notes != null && notes.isNotEmpty) request.fields['notes'] = notes;
      if (fileUrl != null && fileUrl.isNotEmpty) request.fields['fileUrl'] = fileUrl;

      final multipartFile = http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName ?? 'document.pdf',
      );
      request.files.add(multipartFile);

      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 201 || (streamedResponse.statusCode >= 200 && streamedResponse.statusCode < 300)) {
        return VehicleDocument.fromJson(jsonDecode(responseBody) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(streamedResponse.statusCode, responseBody);
    } else {
      // JSON upload
      final payload = {
        'documentType': documentType,
        'documentNumber': documentNumber,
        'issueDate': issueDate?.toIso8601String().substring(0, 10),
        'expiryDate': expiryDate?.toIso8601String().substring(0, 10),
        'renewDate': renewDate?.toIso8601String().substring(0, 10),
        'notes': notes,
        'fileUrl': fileUrl ?? 'https://storage.cloud.com/stark-vms/sample/doc.pdf',
      };

      final response = await _client.post(
        url,
        headers: ApiConfig.headers(token),
        body: jsonEncode(payload),
      );

      if (response.statusCode == 201 || (response.statusCode >= 200 && response.statusCode < 300)) {
        return VehicleDocument.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    }
  }

  Future<VehicleDocument> updateDocument({
    required String vehicleId,
    required String docId,
    required String documentType,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    DateTime? renewDate,
    String? notes,
    String? fileUrl,
    Uint8List? fileBytes,
    String? fileName,
    String? token,
  }) async {
    final url = ApiConfig.uri('vehicles/$vehicleId/documents/$docId');

    if (fileBytes != null && fileBytes.isNotEmpty) {
      final request = http.MultipartRequest('PUT', url);
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields['documentType'] = documentType;
      if (documentNumber != null && documentNumber.isNotEmpty) request.fields['documentNumber'] = documentNumber;
      if (issueDate != null) request.fields['issueDate'] = issueDate.toIso8601String().substring(0, 10);
      if (expiryDate != null) request.fields['expiryDate'] = expiryDate.toIso8601String().substring(0, 10);
      if (renewDate != null) request.fields['renewDate'] = renewDate.toIso8601String().substring(0, 10);
      if (notes != null && notes.isNotEmpty) request.fields['notes'] = notes;
      if (fileUrl != null && fileUrl.isNotEmpty) request.fields['fileUrl'] = fileUrl;

      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName ?? 'document.pdf',
      ));

      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode >= 200 && streamedResponse.statusCode < 300) {
        return VehicleDocument.fromJson(jsonDecode(responseBody) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(streamedResponse.statusCode, responseBody);
    } else {
      final payload = {
        'documentType': documentType,
        'documentNumber': documentNumber,
        'issueDate': issueDate?.toIso8601String().substring(0, 10),
        'expiryDate': expiryDate?.toIso8601String().substring(0, 10),
        'renewDate': renewDate?.toIso8601String().substring(0, 10),
        'notes': notes,
        if (fileUrl != null && fileUrl.isNotEmpty) 'fileUrl': fileUrl,
      };

      final response = await _client.put(
        url,
        headers: ApiConfig.headers(token),
        body: jsonEncode(payload),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return VehicleDocument.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    }
  }

  Future<void> deleteDocument(String vehicleId, String docId, {String? token}) async {
    final url = ApiConfig.uri('vehicles/$vehicleId/documents/$docId');
    try {
      final response = await _client.delete(url, headers: ApiConfig.headers(token));
      if (response.statusCode == 204 || (response.statusCode >= 200 && response.statusCode < 300)) {
        return;
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to delete vehicle document.');
    }
  }

  Future<List<VehicleDocument>> getExpiringDocuments({int withinDays = 30, String? token}) async {
    final baseUri = ApiConfig.uri('documents/expiring');
    final url = baseUri.replace(queryParameters: {'withinDays': withinDays.toString()});

    try {
      final response = await _client.get(url, headers: ApiConfig.headers(token));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      }
      throw ApiException.fromResponse(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(statusCode: 0, message: 'Failed to fetch expiring documents.');
    }
  }
}
