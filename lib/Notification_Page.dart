import 'package:flutter/material.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List<Map<String, dynamic>> notifications = [
    {
      "id": 1,
      "content": "ถึงเวลารับประทานยาพาราเซตามอล",
    },
    {
      "id": 2,
      "content": "คุณ Caregiver ได้ทำการเชื่อมต่อกับ คุณ Teerapat เรีอยร้อย",
    },
    {
      "id": 3,
      "content": "คุณ Caregiver ได้ยกเลิกการเชื่อมต่อกับ คุณ Teerapat ",
    },
  ];

  void _removeCard(int id) {
    setState(() {
      notifications.removeWhere((notification) => notification['id'] == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.pink,
        title: const Text(
          'การแจ้งเตือน',
          style: TextStyle(
            fontSize: 24,
            color: Colors.white, // เปลี่ยนสีตัวอักษรเป็นสีขาว
          ),
        ),
      ),
      body: Stack(children: [
        // พื้นหลังพร้อมความจาง
        Positioned.fill(
          child: Opacity(
            opacity: 0.3,
            child: Image.asset(
              'assets/images/background.webp',
              fit: BoxFit.cover,
            ),
          ),
        ),
        notifications.isEmpty
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.notifications_off,
                      size: 60,
                      color: Colors.black,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'ไม่มีการแจ้งเตือน',
                      style: TextStyle(fontSize: 18, color: Colors.black),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return Card(
                    margin: const EdgeInsets.all(8.0),
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(notification['id'].toString()),
                      ),
                      title: Text(notification['content']),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _removeCard(notification['id']),
                      ),
                    ),
                  );
                },
              ),
      ]),
    );
  }
}
