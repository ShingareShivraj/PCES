import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocation/model/add_visit_model.dart';
import 'package:geolocation/screens/visit_screens/add_visit/commissioning_report_view.dart';
import 'package:geolocation/services/add_visit_services.dart';
import 'package:geolocation/services/complaint_services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'url': 'https://test.invalid',
      'api_key': 'test',
      'api_secret': 'test',
    });
  });

  test('Complaint reads use the Frappe message envelope and ERP IDs', () async {
    const contact = {
      'contact_person_name': 'Asha',
      'contact_person_no': '0012345678',
    };
    expect(ComplaintServices.writableFields, containsAll(contact.keys));
    final service = ComplaintServices(dio: _intercept((request) {
      expect(request.method, 'GET');
      expect(request.headers['Authorization'], 'token test:test');
      return switch (request.path.split('.').last) {
        'get_complaint_access' => {'can_view_all': true, 'can_create': true},
        'get_mobile_complaints' => [
            {
              'name': 'COM-51',
              ...contact,
              'status': 'In Progress',
              'start': request.queryParameters['start']
            },
          ],
        'get_mobile_complaint' => {
            'name': request.queryParameters['complaint_id'],
            ...contact,
            'active_visit': 'VISIT-1'
          },
        _ => throw StateError(request.path),
      };
    }));
    expect((await service.access())['can_create'], true);
    final row = (await service.complaints(50)).single;
    final detail = await service.complaint('COM-51');
    expect(row['start'], 50);
    expect(detail['active_visit'], 'VISIT-1');
    for (final entry in contact.entries) {
      expect(row[entry.key], entry.value);
      expect(detail[entry.key], entry.value);
    }
  });

  test('Complaint creation and report submission encode Frappe arguments',
      () async {
    final service = ComplaintServices(dio: _intercept((request) {
      expect(request.method, 'POST');
      final args = request.data as Map;
      if (request.path.endsWith('.create_mobile_complaint')) {
        expect(jsonDecode(args['data'] as String), {
          'customer': 'CUST-1',
          'company': 'Test Co',
          'assigned_employee': 'EMP-1',
          'contact_person_name': 'Asha',
          'contact_person_no': '+91 0012345678',
        });
        return {'name': 'COM-1', 'status': 'Assigned'};
      }
      expect(request.path, endsWith('.submit_commissioning_report'));
      expect(args['visit_id'], 'VISIT-1');
      expect(jsonDecode(args['items'] as String), [
        {
          'parameter': 'Test parameter',
          'yes': 0,
          'no': 1,
          'remark': 'Test remark'
        },
      ]);
      expect(args.containsKey('end_user_name'), false);
      return {'name': 'REPORT-1', 'docstatus': 1};
    }));
    expect(
        await service.create({
          'customer': 'CUST-1',
          'company': 'Test Co',
          'assigned_employee': 'EMP-1',
          'contact_person_name': 'Asha',
          'contact_person_no': '+91 0012345678',
        }),
        'COM-1');
    expect(
        await service.submitReport(
            'VISIT-1',
            [
              {
                'parameter': 'Test parameter',
                'yes': 0,
                'no': 1,
                'remark': 'Test remark'
              },
            ],
            panelSerial: '',
            endUser: ''),
        'REPORT-1');
  });

  test(
      'Checkout preserves multipart report ID and handles a report-required response',
      () async {
    var conflict = true;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
        final fields = Map.fromEntries((request.data as FormData).fields);
        expect(fields['name'], 'VISIT-1');
        expect(fields['description'], 'Visit remarks');
        expect(fields['complaint_status'], 'Resolved');
        expect(fields['commissioning_report_id'], 'REPORT-1');
        handler
            .resolve(Response(requestOptions: request, statusCode: 200, data: {
          'data': conflict
              ? {'code': AddVisitServices.reportRequired}
              : {'name': 'VISIT-1', 'status': 'Completed'},
        }));
      }));
    final service = AddVisitServices(dio: dio);
    final visit = AddVisitModel(
      name: 'VISIT-1',
      visitTo: 'Complaint',
      visitor: 'COM-1',
      description: 'Visit remarks',
      complaintStatus: 'Resolved',
    )..commissioningReportId = 'REPORT-1';
    expect((await service.addVisit(visit, null))['code'],
        AddVisitServices.reportRequired);
    conflict = false;
    expect((await service.addVisit(visit, null))['status'], 'Completed');
  });

  test('Customer and Lead visits omit the report field', () {
    for (final type in ['Customer', 'Lead']) {
      expect(AddVisitModel(visitTo: type).toJson(),
          isNot(contains('commissioning_report_id')));
    }
  });

  testWidgets('Closing commissioning returns no report ID', (tester) async {
    String? report = 'unset';
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          report = await Navigator.of(context).push<String>(MaterialPageRoute(
            builder: (_) => const CommissioningReportView(
              visitId: 'VISIT-1',
              checkout: {
                'complaint': 'COM-1',
                'customer': 'CUST-1',
                'date': '2026-11-30',
                'template': 'VCB/PCVCB Parameter',
                'items': [
                  {'parameter': 'Template parameter', 'yes': 0, 'no': 0}
                ],
              },
            ),
          ));
        },
        child: const Text('Open report'),
      ),
    ))));
    await tester.tap(find.text('Open report'));
    await tester.pumpAndSettle();
    expect(find.text('Template parameter'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(report, isNull);
  });
}

Dio _intercept(Object Function(RequestOptions) response) => Dio()
  ..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
    handler.resolve(Response(
      requestOptions: request,
      statusCode: 200,
      data: {'message': response(request)},
    ));
  }));
