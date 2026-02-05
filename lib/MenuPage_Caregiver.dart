import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pill_counting/Disconnect_User.dart';
import 'package:pill_counting/Connect_User.dart';
import 'package:pill_counting/Medication_history.dart';
import 'package:pill_counting/Pills_Manage_User.dart';
import 'package:pill_counting/Pills_List.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MenuPageCaregiver extends StatefulWidget {
  const MenuPageCaregiver({super.key});

  @override
  State<MenuPageCaregiver> createState() => _MenuPageCaregiverState();
}

class _MenuPageCaregiverState extends State<MenuPageCaregiver> {
  String role = '';
  Future<void> getrole() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      role = prefs.getString('role_name') ?? '';
    });
  }

  @override
  void initState() {
    super.initState();
    getrole();
  }

  Widget buildMenuButton(
      String label, String imagePath, VoidCallback onPressed) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        margin: const EdgeInsets.all(7),
        padding: const EdgeInsets.all(10),
        constraints: const BoxConstraints(
          maxWidth: 150,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  imagePath,
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  softWrap: true, // ให้ข้อความขึ้นบรรทัดใหม่
                  maxLines: null, // ไม่จำกัดบรรทัด
                  overflow: TextOverflow.visible, // แสดงข้อความทั้งหมด
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        SystemNavigator.pop(); // ออกจากแอป
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.pink,
          title: const Text(
            'เมนูสำหรับผู้ดูแล',
            style: TextStyle(
              fontSize: 24,
              color: Colors.white,
            ),
          ),
          automaticallyImplyLeading: false,
        ),
        body: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/background.webp'),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                // ignore: deprecated_member_use
                Colors.white.withOpacity(0.3), // ปรับความจาง (0.0-1.0)
                BlendMode.dstATop,
              ), // ให้รูปเต็มพื้นที่
            ),
          ),
          child: Center(
            child: GridView.count(
              padding: const EdgeInsets.all(8),
              crossAxisCount: 2, // Two columns
              childAspectRatio: 0.9, // Square ratio
              children: [
                buildMenuButton(
                  'เชื่อมต่อกับ\nผู้สูงอายุ',
                  'assets/images/icon_Connection_user.webp', // Image for Connect User
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const Connect_User()),
                    );
                  },
                ),
                buildMenuButton(
                  'ผู้สูงอายุที่ดูแลอยู่',
                  'assets/images/icon_Disconnect_user.webp', // Image for Disconnect User
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const DisconnectUser()),
                    );
                  },
                ),
                buildMenuButton(
                  'สารบัญยา',
                  'assets/images/icon_Pills_List.webp', // Image for Pill List
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const PillsList()),
                    );
                  },
                ),
                buildMenuButton(
                  'จัดการยาผู้สูงอายุ',
                  'assets/images/icon_Pills_Manage.webp', // Image for Manage Pills
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const PillsManage()),
                    );
                  },
                ),
                buildMenuButton(
                  'ประวัติถ่ายภาพยา',
                  'assets/images/icon_Medication_history.webp',
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => MedicationHistory(userRole: role)),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
