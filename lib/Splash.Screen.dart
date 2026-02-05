import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:pill_counting/Token.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';
import 'package:http/http.dart' as http;

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  Future<void> saveFcmToken(String accId) async {
    String? fcmToken = await messaging.getToken(); // Get FCM token
    final Map<String, dynamic> requestBody = {
      'accId': accId,
      'token': fcmToken,
    };

    try {
      final response = await http.post(
        Uri.parse("${dotenv.env['path']}/api/msg"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        print('FCM token saved or updated successfully');
      } else {
        print('Failed to save FCM token: ${response.body}');
      }
    } catch (error) {
      print('Error sending FCM token: $error');
    }
  }

  @override
  void initState() {
    super.initState();
    checkAuthStatus(context);
  }

  void checkAuthStatus(BuildContext context) async {
    final token = await getToken();
    print('token ss-=-=-=-=>: $token');

    if (token != null) {
      final isValid = await AuthService().validateToken(token);
      print('isValid-=-=-=-=>: $isValid');
      if (isValid) {
        final pref = await SharedPreferences.getInstance();
        final acc_id = pref.getInt('id').toString();
        if ( acc_id != '') {
          saveFcmToken(acc_id); // ส่ง token ไปยัง API
        }
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        await removeToken();
        Navigator.pushReplacementNamed(context, '/login');
      }
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
