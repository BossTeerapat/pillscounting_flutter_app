import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:pill_counting/Camera_Page.dart';
import 'package:pill_counting/MenuPage_Caregiver.dart';
import 'package:pill_counting/MenuPage_User.dart';
import 'package:pill_counting/User_LinkPage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Homepage extends StatefulWidget {
  @override
  // ignore: library_private_types_in_public_api
  _HomepageState createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  int _currentIndex = 1; // Index เริ่มต้น (เริ่มที่ปุ่ม Home)
  bool _isLoading = true;
  List<Widget> _pages = [];

  void loadAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final roleName = prefs.getString('role_name') ?? '';
    if (roleName == 'caregiver') {
      setState(() {
        _pages = [
          const CameraPage(),
          const MenuPageCaregiver(),
          const UserLinkPage(),
        ];
      });
    } else if (roleName == 'user') {
      setState(() {
        _pages = [
          const CameraPage(),
          const MenuPageUser(),
          const UserLinkPage(),
        ];
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  void initState() {
    super.initState();
    loadAccount();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator()) // Show loading indicator
          : _pages[_currentIndex], // Show content when loading is done-------------------------------------------error
      bottomNavigationBar: _isLoading
          ? null // Hide bottom navigation while loading
          : CurvedNavigationBar(
              backgroundColor: Colors.white,
              height: 70,
              color: Colors.pink,
              items: const [
                Icon(Icons.camera_alt, size: 40, color: Colors.white),
                Icon(Icons.home, size: 40, color: Colors.white), // Caregiver
                Icon(Icons.supervised_user_circle_sharp,
                    size: 40, color: Colors.white),
              ],
              index: _currentIndex,
              onTap: (index) {
                setState(() {
                  _currentIndex = index; // Change page on tap
                });
              },
            ),
    );
  }
}
