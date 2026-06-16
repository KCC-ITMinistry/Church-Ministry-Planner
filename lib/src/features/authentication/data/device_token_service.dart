import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class DeviceTokenService {
  final FirebaseMessaging _firebaseMessaging;
  final SupabaseClient _supabase;

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  
  // Track current user ID to save token against
  String? _currentUserId;
  // Subscriptions
  StreamSubscription? _tokenRefreshSubscription;
  StreamSubscription? _connectivitySubscription;
  // Flag for pending sync
  bool _needsSync = false;

  DeviceTokenService(this._firebaseMessaging, this._supabase);

  Future<void> init() async {
    print('DeviceTokenService: Initializing...');
    
    // 1. Initialize Local Notifications
    const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _localNotifications.initialize(initSettings);

    // 2. Create High Importance Channel
    const androidChannel = AndroidNotificationChannel(
      'high_importance_channel', // id
      'High Importance Notifications', // title
      description: 'This channel is used for important notifications.', // description
      importance: Importance.max,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    // 3. Request Permissions
    await requestPermission();

    // 4. Handle Foreground Messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('DeviceTokenService: Foreground message received: ${message.messageId}');
      
      final notification = message.notification;
      final android = message.notification?.android;

      if (notification != null && android != null) {
        _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              androidChannel.id,
              androidChannel.name,
              channelDescription: androidChannel.description,
              icon: android.smallIcon,
            ),
          ),
        );
      }
    });
    
    // 5. Setup Token Auto-Refresh Listener
    _setupTokenRefreshListener();
    
    // 6. Setup Connectivity Listener
    _setupConnectivityListener();
  }
  
  void _setupTokenRefreshListener() {
    _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = _firebaseMessaging.onTokenRefresh.listen((newToken) {
      print('DeviceTokenService: Token Refreshed: $newToken');
      if (_currentUserId != null) {
        saveToken(_currentUserId!);
      }
    });
  }
  
  void _setupConnectivityListener() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
       // results is a List<ConnectivityResult> in newer versions
       // Verify if we have minimal internet connection
       final isConnected = results.any((r) => r == ConnectivityResult.mobile || r == ConnectivityResult.wifi);
       if (isConnected && _needsSync && _currentUserId != null) {
         print('DeviceTokenService: Internet restored. Retrying token sync...');
         saveToken(_currentUserId!);
       }
    });
  }

  Future<String?> getFCMToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      print('DeviceTokenService: FCM Token: $token');
      return token;
    } catch (e) {
      print('Error getting FCM token: $e');
      return null;
    }
  }

  Future<void> requestPermission() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      print('User granted permission: ${settings.authorizationStatus}');
    } catch (e) {
      print('Error requesting permission: $e');
    }
  }

  Future<void> saveToken(String userId) async {
    _currentUserId = userId; // Keep track of user for refreshes
    
    try {
      // Check connectivity first
      final connectivityResult = await Connectivity().checkConnectivity();
      final isConnected = connectivityResult.any((r) => r == ConnectivityResult.mobile || r == ConnectivityResult.wifi);
      
      if (!isConnected) {
        print('DeviceTokenService: No internet. Queuing token sync for later.');
        _needsSync = true;
        return;
      }

      final token = await getFCMToken();
      if (token == null) return;

      await _supabase.from('device_token').upsert({
        'id': userId,
        'fcm_token': token,
        'updated_at': DateTime.now().toIso8601String(),
        'added_by': userId,
      });
      
      print('FCM Token saved for user: $userId');
      _needsSync = false; // Reset flag on success
      
    } catch (e) {
      print('Error saving FCM token: $e');
      // If error (e.g. timeout), maybe flag for retry?
      // For now, rely on next app open or next connectivity change if it was network related.
       if (e.toString().contains('SocketException') || e.toString().contains('Network')) {
         _needsSync = true;
       }
    }
  }

  Future<void> deleteToken(String userId) async {
    try {
      await _supabase.from('device_token').delete().eq('id', userId);
      await _firebaseMessaging.deleteToken();
      print('FCM Token deleted for user: $userId');
      
      _currentUserId = null; // Clear session tracking
      _needsSync = false;
      
    } catch (e) {
      print('Error deleting FCM token: $e');
    }
  }
  
  void dispose() {
    _tokenRefreshSubscription?.cancel();
    _connectivitySubscription?.cancel();
  }
}
