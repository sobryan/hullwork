import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'https://hullwork-api-935429422739.us-central1.run.app/api';

  String? _token;

  void setToken(String? token) => _token = token;

  Future<Map<String, String>> _headers() async {
    if (_token == null) throw Exception('Not authenticated');
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_token',
    };
  }

  Future<dynamic> _request(String method, String path,
      {Map<String, dynamic>? body, Map<String, String>? queryParams}) async {
    var uri = Uri.parse('$baseUrl$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    final headers = await _headers();
    http.Response res;

    switch (method) {
      case 'GET':
        res = await http.get(uri, headers: headers);
        break;
      case 'POST':
        res = await http.post(uri,
            headers: headers, body: body != null ? jsonEncode(body) : null);
        break;
      case 'PUT':
        res = await http.put(uri,
            headers: headers, body: body != null ? jsonEncode(body) : null);
        break;
      case 'DELETE':
        res = await http.delete(uri, headers: headers);
        break;
      default:
        throw Exception('Unknown method: $method');
    }

    if (res.statusCode == 204) return null;

    if (res.statusCode >= 400) {
      String message;
      try {
        final data = jsonDecode(res.body);
        message = data['detail'] ?? 'Request failed: ${res.statusCode}';
      } catch (_) {
        message = 'Request failed: ${res.statusCode}';
      }
      throw Exception(message);
    }

    return jsonDecode(res.body);
  }

  // Auth
  Future<Map<String, dynamic>> getMe() async =>
      Map<String, dynamic>.from(await _request('GET', '/auth/me'));

  Future<Map<String, dynamic>> register(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('POST', '/auth/register', body: data));

  // Customers
  Future<List<dynamic>> listCustomers() async =>
      List<dynamic>.from(await _request('GET', '/customers'));

  Future<Map<String, dynamic>> createCustomer(
          Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('POST', '/customers', body: data));

  Future<Map<String, dynamic>> updateCustomer(
          String id, Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('PUT', '/customers/$id', body: data));

  Future<void> deleteCustomer(String id) async =>
      await _request('DELETE', '/customers/$id');

  // Work Orders
  Future<List<dynamic>> listWorkOrders({String? status}) async =>
      List<dynamic>.from(await _request('GET', '/work-orders',
          queryParams: {if (status != null) 'status': status}));

  Future<Map<String, dynamic>> getWorkOrder(String id) async =>
      Map<String, dynamic>.from(await _request('GET', '/work-orders/$id'));

  Future<Map<String, dynamic>> createWorkOrder(
          Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('POST', '/work-orders', body: data));

  Future<Map<String, dynamic>> updateWorkOrder(
          String id, Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('PUT', '/work-orders/$id', body: data));

  Future<void> deleteWorkOrder(String id) async =>
      await _request('DELETE', '/work-orders/$id');

  Future<Map<String, dynamic>> addWorkOrderLine(
          String workOrderId, Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('POST', '/work-orders/$workOrderId/lines',
              body: data));

  Future<Map<String, dynamic>> updateWorkOrderLine(
          String workOrderId, String lineId, Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('PUT', '/work-orders/$workOrderId/lines/$lineId',
              body: data));

  Future<void> deleteWorkOrderLine(
          String workOrderId, String lineId) async =>
      await _request('DELETE', '/work-orders/$workOrderId/lines/$lineId');

  // Photos / AI Assessment
  Future<Map<String, dynamic>> assessPhoto(
      String workOrderId, String filePath) async {
    final uri = Uri.parse('$baseUrl/work-orders/$workOrderId/assess-photo');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $_token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamedRes = await request.send();
    final res = await http.Response.fromStream(streamedRes);
    if (res.statusCode >= 400) {
      String message;
      try {
        final data = jsonDecode(res.body);
        message = data['detail'] ?? 'Upload failed: ${res.statusCode}';
      } catch (_) {
        message = 'Upload failed: ${res.statusCode}';
      }
      throw Exception(message);
    }
    return Map<String, dynamic>.from(jsonDecode(res.body));
  }

  Future<List<dynamic>> listPhotos(String workOrderId) async =>
      List<dynamic>.from(
          await _request('GET', '/work-orders/$workOrderId/photos'));

  // Bays
  Future<List<dynamic>> listBays() async =>
      List<dynamic>.from(await _request('GET', '/bays'));

  Future<Map<String, dynamic>> createBay(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('POST', '/bays', body: data));

  Future<Map<String, dynamic>> updateBay(
          String id, Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('PUT', '/bays/$id', body: data));

  // Parts
  Future<List<dynamic>> listParts({String? search}) async =>
      List<dynamic>.from(await _request('GET', '/parts',
          queryParams: {if (search != null && search.isNotEmpty) 'search': search}));

  Future<Map<String, dynamic>> createPart(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('POST', '/parts', body: data));

  Future<Map<String, dynamic>> updatePart(
          String id, Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(
          await _request('PUT', '/parts/$id', body: data));

  Future<void> deletePart(String id) async =>
      await _request('DELETE', '/parts/$id');

  // Schedule
  Future<List<dynamic>> getCalendar({String? start, String? end}) async =>
      List<dynamic>.from(await _request('GET', '/scheduling/calendar',
          queryParams: {
            if (start != null) 'start': start,
            if (end != null) 'end': end,
          }));

  Future<List<dynamic>> getUpcoming({int? days}) async =>
      List<dynamic>.from(await _request('GET', '/scheduling/upcoming',
          queryParams: {if (days != null) 'days': days.toString()}));

  // Dashboard
  Future<Map<String, dynamic>> getStats() async =>
      Map<String, dynamic>.from(await _request('GET', '/dashboard/stats'));
}
