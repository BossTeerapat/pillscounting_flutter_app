import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pill_counting/Login_Page.dart';
import 'package:pill_counting/Splash.Screen.dart';
import 'package:pill_counting/home_page.dart';
import 'package:http/http.dart' as http;

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> setupLocalNotifications() async {
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'medication_reminders', 
    'Medication Reminders',
    description: 'This channel is used for medication reminders.',
    importance: Importance.high,
  );

  final InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  // 🟢 สร้าง Notification Channel
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
}

void showNotification(RemoteNotification? notification) {
  if (notification == null) return;

  var android = AndroidNotificationDetails('channel_id', 'channel_name',
      importance: Importance.max, priority: Priority.high);
  var platform = NotificationDetails(android: android);

  flutterLocalNotificationsPlugin.show(
    0,
    notification.title,
    notification.body,
    platform,
  );
}

Future<void> backgroundHandler(RemoteMessage message) async {
  print("📩 Background Notification: ${message.notification?.title}");
}

// Foreground Handler (เมื่อแอปเปิดอยู่)
void foregroundHandler(RemoteMessage message) {
  print("📩 Foreground Notification: ${message.notification?.title}");
  showNotification(message.notification); // ใช้ flutter_local_notifications
}



// ฟังก์ชันนี้ส่ง FCM Token ไปยังเซิร์ฟเวอร์ Node.js
Future<void> sendFcmTokenToServer(String token) async {
  final url = Uri.parse(
      'http://your-server-url.com/save-token'); // URL ของ API ที่เซิร์ฟเวอร์ Node.js
  final response = await http.post(url, body: {'fcm_token': token});

  if (response.statusCode == 200) {
    print("Token sent successfully");
  } else {
    print("Failed to send token");
  }
}

void requestNotificationPermission() async {
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  if (settings.authorizationStatus == AuthorizationStatus.authorized) {
    print("✅ Notification permission granted.");
  } else {
    print("❌ Notification permission denied.");
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // สำหรับ async code ใน main
  await Firebase.initializeApp(); // เริ่มต้น Firebase
  await setupLocalNotifications();
  await dotenv.load(fileName: ".env");
  // ตั้งค่า Foreground & Background Listener
  FirebaseMessaging.onBackgroundMessage(backgroundHandler);
  FirebaseMessaging.onMessage.listen(foregroundHandler);
  requestNotificationPermission();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.pink[50],
      ),
      initialRoute: "/",
      routes: {
        "/": (context) => SplashScreen(),
        "/home": (context) => Homepage(),
        "/login": (context) => LoginPage(),
      },
    );
  }
}
