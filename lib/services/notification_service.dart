import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:stacked_services/stacked_services.dart';

import '../router.router.dart';
import '../screens/visit_screens/add_visit/add_visit_view.dart';
import 'add_visit_services.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _openingComplaint = false;

  static Future<String?> getFCMToken() {
    return FirebaseMessaging.instance.getToken();
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );

      await flutterLocalNotificationsPlugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (response) {
          unawaited(_handleLocalPayload(response.payload));
        },
      );

      final localLaunch =
      await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
      final initialMessage =
      await FirebaseMessaging.instance.getInitialMessage();

      FirebaseMessaging.onMessage.listen(_handleForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(handleNavigation);

      if (initialMessage != null) {
        handleNavigation(initialMessage);
      } else if (localLaunch?.didNotificationLaunchApp == true) {
        unawaited(_handleLocalPayload(
          localLaunch?.notificationResponse?.payload,
        ));
      }
    } catch (_) {
      _initialized = false;
      rethrow;
    }
  }

  void _handleForeground(RemoteMessage message) {
    final data = message.data;
    final title = data['title']?.toString() ??
        message.notification?.title ??
        'New Notification';
    final body = data['body']?.toString() ??
        message.notification?.body ??
        'You have an update';

    unawaited(flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch & 0x7fffffff,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'channel_id',
          'channel_name',
          importance: Importance.max,
          priority: Priority.high,
          icon: 'ic_notification',
          autoCancel: true,
          styleInformation: BigPictureStyleInformation(
            DrawableResourceAndroidBitmap('big_image'),
            largeIcon: DrawableResourceAndroidBitmap('ic_notification'),
          ),
        ),
      ),
      payload: jsonEncode(data),
    ));
  }

  void handleNavigation(RemoteMessage message) {
    unawaited(_handleNotificationData(message.data));
  }

  Future<void> _handleLocalPayload(String? payload) async {
    if (payload == null || payload.isEmpty) return;

    final Object? data;
    try {
      data = jsonDecode(payload);
    } on FormatException {
      return;
    }

    if (data is Map<String, dynamic>) {
      await _handleNotificationData(data);
    }
  }

  Future<void> _handleNotificationData(Map<String, dynamic> data) async {
    final navigator = StackedService.navigatorKey?.currentState;
    if (navigator == null || !navigator.mounted) return;

    switch (data['type']) {
      case 'Complaint':
        final complaintId = data['docname']?.toString().trim();
        if (complaintId == null || complaintId.isEmpty) return;
        await _openComplaint(navigator, complaintId);
        return;
      case 'Visit':
        navigator.pushNamed(Routes.visitScreen);
        return;
      case 'Lead':
        navigator.pushNamed(Routes.leadListScreen);
        return;
    }
  }

  Future<void> _openComplaint(
      NavigatorState navigator,
      String complaintId,
      ) async {
    if (_openingComplaint) return;
    _openingComplaint = true;

    try {
      final activeVisit = await AddVisitServices().getActiveVisit();
      if (!navigator.mounted) return;

      var visitId = '';
      if (activeVisit?.status == 'In Progress') {
        if (activeVisit?.visitTo != 'Complaint' ||
            activeVisit?.visitor != complaintId) {
          ScaffoldMessenger.maybeOf(navigator.context)?.showSnackBar(
            const SnackBar(
              content: Text(
                'Complete your active visit before starting another.',
              ),
            ),
          );
          return;
        }

        visitId = activeVisit?.name ?? '';
        if (visitId.isEmpty) return;
      }

      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => AddVisitScreen(
            VisitId: visitId,
            complaintId: complaintId,
          ),
        ),
      );
    } finally {
      _openingComplaint = false;
    }
  }
}