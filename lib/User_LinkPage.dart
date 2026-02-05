import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pill_counting/Login_Page.dart';
import 'package:pill_counting/Token.dart';
import 'package:pill_counting/components/Service_App.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class UserLinkPage extends StatefulWidget {
  const UserLinkPage({super.key});

  @override
  State<UserLinkPage> createState() => _UserlinkState();
}

class _UserlinkState extends State<UserLinkPage> {
  List<dynamic> users = [];
  List<Map<String, dynamic>> caregiver = [];
  String id_role = '';
  int id_to_find = 0;
  late Future<Map<String, dynamic>> fetchFuture;

  void logout() async {
    final prefs = await SharedPreferences.getInstance();

    try {
      await prefs.clear(); // ลบข้อมูลทั้งหมด
      removeToken();
      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      print('Error during logout: $e');
    }
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();
    print('prefs-=-=-=-=>: ${prefs.getString('name')}');

    try {
      id_role = prefs.getString('role_name') ?? '';
      id_to_find = prefs.getInt('id') ?? 0;
      setState(() {
        users.add({
          'id': prefs.getInt('id'),
          'firstname': prefs.getString('firstname') ?? 'ไม่มีข้อมูล',
          'lastname': prefs.getString('lastname') ?? 'ไม่มีข้อมูล',
          'gender': prefs.getString('gender') ?? 'ไม่มีข้อมูล',
          'birth_date': prefs.getString('birth_date') ?? 'ไม่มีข้อมูล',
          'phone': prefs.getString('phone') ?? 'ไม่มีข้อมูล',
          'role_name': prefs.getString('role_name') ?? 'ไม่มีข้อมูล',
          'id_account': prefs.getString('id_account') ?? 'ไม่มีข้อมูล',
          'email': prefs.getString('email') ?? 'ไม่มีข้อมูล',
        });
      });
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  Future<bool> signOutFromGoogle() async {
    try {
      await GoogleSignIn().disconnect();
      await GoogleSignIn().signOut();
      await FirebaseAuth.instance.signOut();
      return true;
    } catch (e) {
      print('Logout exception: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> fetchAccount({
    required int idToFind,
    required String idRole,
  }) async {
    try {
      print('idRole in link-=-=-=-=>: $idRole');
      print('idToFind in link -=-=-=-=>: $idToFind');

      final res = await http.get(Uri.parse(
          "${dotenv.env['path']}/api/account?id_to_find=${idToFind.toString()}&id_role=${idRole.toString()}"));
      print("@url-=-=-=-=>: $res");

      if (res.statusCode == 200) {
        final Map<String, dynamic> decodedResponse = jsonDecode(res.body);
        print('decodedResponse to care -=-=-=-=>: ${decodedResponse}');
        if (decodedResponse['status'] == 200) {
          final List<dynamic> resData = decodedResponse['res'];
          print('resData -=-=-=-=> $resData');
          if (idRole == 'user' &&
              resData.any((item) => item['role']['role'] == 'user')) {
            return {'success': true, 'data': []}; // ส่งค่าว่างกลับไป
          }
          return {'success': true, 'data': decodedResponse['res']};
        } else {
          return {'success': false, 'message': decodedResponse['msg']};
        }
      } else {
        return {'success': false, 'message': 'HTTP Error: ${res.statusCode}'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  @override
  void initState() {
    super.initState();
    fetchFuture = () async {
      await loadData();
      return fetchAccount(idToFind: id_to_find, idRole: id_role);
    }();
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
              'ข้อมูลผู้ใช้งาน',
              style: TextStyle(
                fontSize: 24,
                color: Colors.white,
              ),
            ),
            automaticallyImplyLeading: false,
          ),
          body: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: const AssetImage('assets/images/background.webp'),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.white.withOpacity(0.3), // ปรับความจาง
                      BlendMode.dstATop,
                    ),
                  ),
                ),
              ),
              FutureBuilder<Map<String, dynamic>>(
                future: fetchFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  } else if (snapshot.hasData &&
                      snapshot.data!['success'] == true) {
                    print(
                        'data snapshot _______________ ${snapshot.data!['data']} ___________________');
                    final dynamic dataList =
                        snapshot.data!['data'] as List<dynamic>;
                    return SingleChildScrollView(
                      child: Container(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (users.isNotEmpty) _buildCard(users[0]),
                            const SizedBox(height: 16), //ระยะห่าง card ใบแรก
                            if (dataList.isNotEmpty)
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: dataList.length,
                                itemBuilder: (context, index) {
                                  return _buildCard(dataList[index]);
                                },
                              ),
                          ],
                        ),
                      ),
                    );
                  } else {
                    return const Center(child: Text('ไม่มีข้อมูลที่จะแสดง'));
                  }
                },
              ),
            ],
          )),
    );
  }

  Widget _buildCard(Map<String, dynamic> data) {
    return Card(
      elevation: 6,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  data['role_name'] ?? data['role']['role'],
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                data['role_name'] != null
                    ? Align(
                        alignment: Alignment.center,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            bool confirm = await showDialog(
                              context: context,
                              barrierDismissible: false, // ปิดการกดนอกหน้าต่าง
                              builder: (BuildContext context) {
                                return AlertDialog(
                                  title: const Text(
                                    'ยืนยันการ Logout',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  content: const Text(
                                    'คุณต้องการออกจากระบบใช่หรือไม่?',
                                    style: TextStyle(fontSize: 18),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () {
                                        Navigator.of(context).pop(false);
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.green,
                                      ),
                                      child: const Text(
                                        'ยกเลิก',
                                        style: TextStyle(fontSize: 18),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        signOutFromGoogle();
                                        logout();
                                        Navigator.of(context).pop(true);
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.red,
                                      ),
                                      child: const Text(
                                        'ยืนยัน',
                                        style: TextStyle(fontSize: 18),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                            if (confirm == true) {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => LoginPage()),
                                (route) => false,
                              );
                            }
                          },
                          icon: const Icon(
                            Icons.logout,
                            size: 24,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Logout',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            fixedSize: const Size(128, 32),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      )
                    : SizedBox.shrink(),
              ],
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 64,
                    backgroundImage: AssetImage(
                      getGender(
                        data['gender'],
                        data['role_name'] != null
                            ? data['role_name']
                            : data['role']['role'],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16), // เพิ่มช่องว่างระหว่างรูปกับข้อมูล
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${utf8.decode(data['firstname'].codeUnits)} ${utf8.decode(data['lastname'].codeUnits)}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'เพศ: ${utf8.decode(data['gender'].codeUnits)}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    Text(
                      'อายุ: ${calculateAge(data['birth_date'])} ปี',
                      style: const TextStyle(fontSize: 16),
                    ),
                    Text(
                      'โทรศัพท์: ${data['phone']}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    Text(
                      'ID: ${data['id_account']}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    Text(
                      'email: ${data['email']}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
