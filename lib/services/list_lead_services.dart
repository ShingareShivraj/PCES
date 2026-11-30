import 'dart:convert';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:logger/logger.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import '../model/list_lead_model.dart';

class ListLeadServices {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      responseType: ResponseType.json,
    ),
  );

  final Logger _log = Logger();

  Future<String> _baseUrl() async => await geturl();
  Future<String> _token() async => await getTocken();
  Future<List<ListLeadModel>> fetchLeadList({
    String view = 'all',
  }) async {
    final result = await fetchLeadPage(view: view);
    return result.leads;
  }

  Future<LeadListResult> fetchLeadPage({
    String search = '',
    String territory = '',
    String view = 'all',
    int page = 1,
    int pageLength = 20,
  }) async {
    try {
      final url =
          '${await _baseUrl()}/api/method/'
          'mobile.mobile_env.lead.get_leads';

      final response = await _dio.get(
        url,
        queryParameters: {
          'page': page,
          'page_length': pageLength,
          'view': view,
          if (search.trim().isNotEmpty)
            'search': search.trim(),
          if (territory.trim().isNotEmpty)
            'territory': territory.trim(),
        },
        options: Options(
          headers: {'Authorization': await _token()},
        ),
      );

      final body = response.data;
      if (body is! Map) {
        throw const FormatException('Invalid Lead response');
      }

      final data = body['data'];
      if (data is! Map) {
        throw const FormatException(
          'Lead response does not contain data',
        );
      }

      return LeadListResult.fromJson(
        Map<String, dynamic>.from(data),
      );
    } on DioException catch (e) {
      _showDioError(e, 'Unable to fetch Leads');
      rethrow;
    } catch (e, stackTrace) {
      _log.e(
        'Unable to fetch Leads',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<List<ListLeadModel>> fetchfilterquotation(
      String territory,
      String customerName,
      ) async {
    final result = await fetchLeadPage(
      territory: territory,
      search: customerName,
      view: 'all',
      page: 1,
      pageLength: 100,
    );

    return result.leads;
  }

  Future<List<String>> fetchterritory() async {
    baseurl = await geturl();
    try {
      var dio = Dio();
      var response = await dio.request(
        '$baseurl/api/resource/Territory?limit_page_length=99',
        options: Options(
          method: 'GET',
          headers: {'Authorization': await getTocken()},
        ),
      );

      if (response.statusCode == 200) {
        var jsonData = json.encode(response.data);
        Map<String, dynamic> jsonDataMap = json.decode(jsonData);
        List<dynamic> dataList = jsonDataMap["data"];
        Logger().i(dataList);
        List<String> namesList =
            dataList.map((item) => item["name"].toString()).toList();
        return namesList;
      } else {
        Fluttertoast.showToast(msg: "Unable to fetch industry type");
        return [];
      }
    } catch (e) {
      Logger().e(e);
      Fluttertoast.showToast(msg: "Unauthorized industry!");
      return [];
    }
  }

  Future<List<String>> getcustomer() async {
    baseurl = await geturl();
    try {
      var dio = Dio();
      var response = await dio.request(
        '$baseurl/api/method/mobile.mobile_env.app.filter_customer_list',
        options: Options(
          method: 'GET',
          headers: {'Authorization': await getTocken()},
        ),
      );

      if (response.statusCode == 200) {
        var jsonData = json.encode(response.data);
        Map<String, dynamic> jsonDataMap = json.decode(jsonData);
        List<dynamic> dataList = jsonDataMap["data"];
        Logger().i(dataList);
        List<String> namesList =
            dataList.map((item) => item["company_name"].toString()).toList();
        return namesList;
      } else {
        Fluttertoast.showToast(msg: "UNABLE TO get notes!");
        return [];
      }
    } on DioException catch (e) {
      Fluttertoast.showToast(
        gravity: ToastGravity.BOTTOM,
        msg:
            'Error: ${e.response!.data["exception"].toString().split(":").elementAt(1).trim()} ',
        textColor: Color(0xFFFFFFFF),
        backgroundColor: Color(0xFFBA1A1A),
      );
      Logger().e(e);
    }
    return [];
  }

  Future<bool> assignLead({
    required String lead,
    required String employee,
  }) async {
    try {
      final url =
          '${await _baseUrl()}/api/method/'
          'mobile.mobile_env.lead.assign_lead';

      final response = await _dio.post(
        url,
        data: {
          'lead': lead,
          // Employee document name, not User email.
          'assigned_to': employee,
        },
        options: Options(
          headers: {'Authorization': await _token()},
        ),
      );

      return response.statusCode == 200;
    } on DioException catch (e) {
      _showDioError(e, 'Unable to assign Lead');
      return false;
    } catch (e, stackTrace) {
      _log.e(
        'Unable to assign Lead',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> unassignLead(String lead) async {
    try {
      final url =
          '${await _baseUrl()}/api/method/'
          'mobile.mobile_env.lead.unassign_lead';

      final response = await _dio.post(
        url,
        data: {'lead': lead},
        options: Options(
          headers: {'Authorization': await _token()},
        ),
      );

      return response.statusCode == 200;
    } on DioException catch (e) {
      _showDioError(e, 'Unable to remove Lead assignment');
      return false;
    } catch (e, stackTrace) {
      _log.e(
        'Unable to remove Lead assignment',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  void _showDioError(
      DioException error,
      String fallbackMessage,
      ) {
    String message = fallbackMessage;
    final responseData = error.response?.data;

    if (responseData is Map) {
      final serverMessage =
          responseData['message'] ??
              responseData['exception'];

      if (serverMessage != null) {
        message = serverMessage.toString();
      }
    }

    _log.e(
      fallbackMessage,
      error: error,
      stackTrace: error.stackTrace,
    );

    Fluttertoast.showToast(
      msg: message,
      gravity: ToastGravity.BOTTOM,
      textColor: Colors.white,
      backgroundColor: const Color(0xFFBA1A1A),
    );
  }
}
