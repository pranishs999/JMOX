// JMO Management System — Firebase Core & Cloud Messaging (FCM) Integration Service
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../firebase_options.dart';
import 'supabase_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('FCM Background Notification: ${message.messageId} | ${message.notification?.title}');
}

class FirebaseNotificationService {
  static final FirebaseNotificationService _instance = FirebaseNotificationService._internal();
  factory FirebaseNotificationService() => _instance;
  FirebaseNotificationService._internal();

  bool _isInitialized = false;
  String? _fcmToken;

  bool get isInitialized => _isInitialized;
  String? get fcmToken => _fcmToken;

  static Future<void> initialize() async {
    try {
      if (kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        debugPrint('Firebase Core initialized successfully.');

        await _instance._initMessaging();
      } else {
        debugPrint('Firebase notice: Platform $defaultTargetPlatform unsupported natively for client Firebase SDK; skipping hardware init.');
      }
    } catch (e) {
      debugPrint('Firebase init notice: $e');
    }
  }

  Future<void> _initMessaging() async {
    try {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint('FCM permission status: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        _fcmToken = await messaging.getToken();
        debugPrint('Device FCM Token: $_fcmToken');

        await sendTokenToBackend(_fcmToken);

        messaging.onTokenRefresh.listen((newToken) async {
          _fcmToken = newToken;
          await sendTokenToBackend(newToken);
        });
      }

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('FCM Foreground Message: ${message.notification?.title} - ${message.notification?.body}');
      });

      _isInitialized = true;
    } catch (e) {
      debugPrint('FCM init notice: $e');
    }
  }

  Future<void> sendTokenToBackend(String? token) async {
    if (token == null || token.isEmpty) return;
    await SupabaseService().saveFcmToken(token);
  }
}

