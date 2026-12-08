import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../../app.dart';
import '../../../core/utils/app_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'features/home_worker/controller/home_worker_controller.dart';
import 'features/notifications/controller/notifications_controller.dart';

class NotificationServices {
  static NotificationServices instance = NotificationServices._();
  NotificationServices._();
  factory NotificationServices() {
    return instance;
  }
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel customChannel =
      AndroidNotificationChannel(
    'salhly_sound_channel',
    'إشعارات صلحلي',
    description: 'قناة إشعارات تطبيق صلحلي بنغمة مخصصة',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('notification_sound'),
  );

  void requestNotificationPermission() async {
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: true,
      badge: true,
      carPlay: true,
      criticalAlert: true,
      provisional: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      if (kDebugMode) {
        print('user granted permission');
      }
    } else if (settings.authorizationStatus ==
        AuthorizationStatus.provisional) {
      if (kDebugMode) {
        print('user granted provisional permission');
      }
    } else {
      if (kDebugMode) {
        print('user denied permission');
      }
    }
  }

  Future<String?> getDeviceToken() async {
    String? token = await messaging.getToken();
    if (token == null || token.isEmpty) return token;

    final lastToken = App.prefs.getString('fcm_token_sent');
    if (lastToken == token) {
      print("FCM token already sent");
      return token;
    }

    await sendToken(token);
    return token;
  }

  void initLocalNotifications() async {
    var androidInitializationSettings =
        const AndroidInitializationSettings('@drawable/ic_stat_notification');
    var iosInitializationSettings = const DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    var initializationSetting = InitializationSettings(
        android: androidInitializationSettings, iOS: iosInitializationSettings);

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSetting,
    );

    // تسجيل قناة الإشعارات بالنغمة المخصصة رسمياً في نظام أندرويد
    final androidPlugin = _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(customChannel);
    }
  }

  void _triggerRealtimeRefresh() {
    if (Get.isRegistered<HomeWorkerController>()) {
      try {
        Get.find<HomeWorkerController>().refreshAllOrders(silent: true);
      } catch (_) {}
    }
    if (Get.isRegistered<NotificationsController>()) {
      try {
        Get.find<NotificationsController>().refreshNotifications();
      } catch (_) {}
    }
  }

  void firebaseInit() {
    initLocalNotifications();
    FirebaseMessaging.onMessage.listen((message) async {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (kDebugMode) {
        print("notifications title:${notification?.title}");
        print("notifications body:${notification?.body}");
        print('count:${android?.count}');
        print('data:${message.data.toString()}');
      }

      showNotification(message);
      _triggerRealtimeRefresh();
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _triggerRealtimeRefresh();
    });
  }

  Future<void> showNotification(RemoteMessage message) async {
    if (message.notification == null) {
      return;
    }
    print(
      " channel id:  ${message.notification?.android?.channelId.toString()}",
    );

    AndroidNotificationDetails androidNotificationDetails =
        const AndroidNotificationDetails(
      'salhly_sound_channel',
      'إشعارات صلحلي',
      channelDescription: 'قناة إشعارات تطبيق صلحلي بنغمة مخصصة',
      icon: '@drawable/ic_stat_notification',
      color: Color(0xFF0284C7),
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('notification_sound'),
      ticker: 'ticker',
    );

    DarwinNotificationDetails darwinNotificationDetails =
        const DarwinNotificationDetails(
            presentAlert: true, presentBadge: true, presentSound: true);

    NotificationDetails notificationDetails = NotificationDetails(
        android: androidNotificationDetails, iOS: darwinNotificationDetails);

    Future.delayed(Duration.zero, () async {
      await _flutterLocalNotificationsPlugin.show(
        0,
        message.notification?.title.toString() ?? '',
        message.notification?.body.toString() ?? '',
        notificationDetails,
      );
    });
  }
}

sendToken(String token) async {
  try {
    String? tokenn = App.prefs.getString('token');
    if (tokenn != null) {
      var headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $tokenn',
      };

      var uri = Uri.parse("${AppApi.baseUrl}/fcm_token");

      var request = http.MultipartRequest('POST', uri);

      request.fields['fcm_token'] = token;

      request.headers.addAll(headers);
      var response = await request.send();
      var data = jsonDecode(await response.stream.bytesToString());
      print(response.statusCode);
      print(data);
      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 220) {
        print("okkkkkkkkkk");
        print("nooooooooooooooooootiiiiii");
        await App.prefs.setString('fcm_token_sent', token);
      } else {}
    }
  } catch (e) {
    print(e);
  }
}
