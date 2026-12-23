import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants.dart';

class ComplaintServices {
  ComplaintServices({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(seconds: 30),
            ));

  final Dio _dio;

  static const pageSize = 50;
  static const writableFields = {
    'customer',
    'company',
    'assigned_employee',
    'complaint_description',
    'scheduled_visit_date',
    'product',
    'serial_no',
    'warranty_type',
    'contact_person_name',
    'contact_person_no',
    'contact_person',
    'contact',
    'contact_name',
    'phone',
    'contact_phone',
    'contact_mobile',
    'site_address',
    'work_instructions',
    'instructions',
    'location',
    'billed',
  };

  Future<Map<String, dynamic>> access() async =>
      _map(await _method('get_complaint_access', {}));

  Future<List<Map<String, dynamic>>> complaints(int start) async =>
      _rows(await _method('get_mobile_complaints', {'start': start}));

  Future<Map<String, dynamic>> complaint(String id) async =>
      _map(await _method('get_mobile_complaint', {'complaint_id': id}));

  Future<String> create(Map<String, String> values) async {
    final result = _map(await _method(
      'create_mobile_complaint',
      {'data': jsonEncode(values)},
      post: true,
    ));
    return _name(result);
  }

  Future<Map<String, dynamic>> commissioning(String visitId) async =>
      _map(await _method('get_commissioning_checkout', {'visit_id': visitId}));

  Future<String> submitReport(
    String visitId,
    List<Map<String, dynamic>> items, {
    required String panelSerial,
    required String endUser,
  }) async {
    final result = _map(await _method(
        'submit_commissioning_report',
        {
          'visit_id': visitId,
          'items': jsonEncode(items),
          if (panelSerial.isNotEmpty) 'panel_sr_no': panelSerial,
          if (endUser.isNotEmpty) 'end_user_name': endUser,
        },
        post: true));
    if (result['docstatus']?.toString() != '1') {
      throw const FormatException('ERP did not confirm report submission.');
    }
    return _name(result);
  }

  Future<List<Map<String, dynamic>>> creationFields() async {
    final result = await _request(
      'api/method/frappe.desk.form.load.getdoctype',
      {'doctype': 'Complaint'},
    );
    final docs = _rows(result['docs']);
    final meta = docs.firstWhere((doc) => doc['name'] == 'Complaint');
    return _rows(meta['fields']);
  }

  Future<String> currentUser() async {
    final result = await _request('api/method/frappe.auth.get_logged_user', {});
    return result['message'] as String;
  }

  Future<List<Map<String, dynamic>>> records(
    String doctype, {
    Map<String, String> filters = const {},
    List<String> fields = const ['name'],
  }) async {
    final result = <Map<String, dynamic>>[];
    for (var start = 0;; start += pageSize) {
      final page = await recordsPage(doctype,
          start: start, filters: filters, fields: fields);
      result.addAll(page);
      if (page.length < pageSize) return result;
    }
  }

  Future<List<Map<String, dynamic>>> recordsPage(
    String doctype, {
    required int start,
    required Map<String, String> filters,
    required List<String> fields,
  }) async {
    final body =
        await _request('api/resource/${Uri.encodeComponent(doctype)}', {
      'fields': jsonEncode(fields),
      'filters': jsonEncode(filters),
      'limit_start': start,
      'limit_page_length': pageSize,
      'order_by': 'name asc',
    });
    return _rows(body['data']);
  }

  Future<dynamic> _method(
    String method,
    Map<String, dynamic> args, {
    bool post = false,
  }) async =>
      (await _request(
        'api/method/mobile.mobile_env.visit.$method',
        args,
        post: post,
      ))['message'];

  Future<Map<String, dynamic>> _request(
    String path,
    Map<String, dynamic> args, {
    bool post = false,
  }) async {
    try {
      final response = await _dio.request(
        '${await geturl()}/$path',
        queryParameters: post ? null : args,
        data: post ? args : null,
        options: Options(
          method: post ? 'POST' : 'GET',
          headers: {'Authorization': await getTocken()},
        ),
      );
      return _map(response.data);
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map) {
        final messages = body['_server_messages'];
        if (messages is String) {
          try {
            final entries = jsonDecode(messages) as List;
            final entry = jsonDecode(entries.last as String) as Map;
            throw Exception(entry['message']);
          } on FormatException {
            // Fall through to the standard error message.
          } on StateError {
            // The server supplied an empty message list.
          }
        }
        throw Exception(
            body['message'] ?? body['exception'] ?? 'ERP request failed.');
      }
      throw Exception(error.message ?? 'Unable to reach ERP.');
    }
  }

  static Map<String, dynamic> _map(dynamic value) =>
      Map<String, dynamic>.from(value as Map);

  static List<Map<String, dynamic>> _rows(dynamic value) =>
      (value as List).map(_map).toList();

  static String _name(Map<String, dynamic> result) {
    final name = result['name']?.toString() ?? '';
    if (name.isEmpty) throw const FormatException('ERP returned no record ID.');
    return name;
  }
}
