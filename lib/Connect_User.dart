import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:pill_counting/components/Service_App.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Connect_User extends StatefulWidget {
  const Connect_User({super.key});

  @override
  State<Connect_User> createState() => _Connect_User();
}

class _Connect_User extends State<Connect_User> {
  final TextEditingController _idController = TextEditingController();
  Map<String, dynamic>? _selectedUser;
  String? _searchError;
  int id = 0;

  Future<void> get_id_account(String idAccount) async {
    try {
      final response = await http.get(
        Uri.parse(
            "${dotenv.env['path']}/api/account/search?id_account=$idAccount"),
      );
      final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));

      if (decodedResponse["status"] == 200 && decodedResponse["res"] != null) {
        setState(() {
          _selectedUser = decodedResponse["res"];
          _searchError = null;
        });
      } else {
        setState(() {
          _selectedUser = null;
          _searchError = "ไม่พบผู้ใช้งานที่มี ID นี้";
        });
      }
    } catch (e) {
      setState(() {
        _searchError = "เกิดข้อผิดพลาดในการค้นหา: $e";
      });
    }
  }

  Future<void> fetchDataFromSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      id = prefs.getInt('id') ?? 0;
    });
  }

  Future<void> put_connection(id, String idAccount) async {
    try {
      final response = await http.put(
        Uri.parse("${dotenv.env['path']}/api/account"),
        body: jsonEncode({'id': id, 'id_account': idAccount}),
        headers: {'Content-Type': 'application/json'},
      );

      final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));
      if (decodedResponse["status"] != 200) {
        print("Error: API returned error status");
        return;
      }

      if (decodedResponse["message"] == "Account already has a care") {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_selectedUser!['firstname']} ${_selectedUser!['lastname']} มีผู้ดูแลแล้ว',
              style: TextStyle(fontSize: 18),
            ),
          ),
        );
      }
      if (decodedResponse["message"] == "Doctor cannot be a care") {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_selectedUser!['firstname']} ${_selectedUser!['lastname']} เป็นผู้ดูแลไม่สามารถเชื่อมต่อได้',
              style: TextStyle(fontSize: 18),
            ),
          ),
        );
      }
      if (decodedResponse["message"] == "Connection success") {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'ลิงค์กับ ${_selectedUser!['firstname']} ${_selectedUser!['lastname']} สำเร็จ',
              style: const TextStyle(fontSize: 18),
            ),
          ),
        );
      }
      print("Connection success");
    } catch (e) {
      print(e);
    }
  }

  void _searchUser() {
    final idAccount = _idController.text.trim();
    if (idAccount.isEmpty) {
      setState(() {
        _searchError = "กรุณากรอก ID ผู้ใช้งาน";
        _selectedUser = null;
      });
    } else {
      get_id_account(idAccount);
    }
  }

  @override
  void initState() {
    super.initState();
    fetchDataFromSharedPreferences();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.pink,
        title: const Text(
          'เชื่อมต่อกับผู้สูงอายุ',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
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
          // เนื้อหาหลัก
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _idController,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.grey[50],
                          labelText: 'ค้นผู้ใช้งาน',
                          hintText: 'กรอก ID ผู้ใช้งาน',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15.0),
                          ),
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _searchUser,
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(
                            MediaQuery.of(context).size.width * 0.2,
                            MediaQuery.of(context).size.height * 0.05),
                      ),
                      child:
                          const Text('ค้นหา', style: TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'ผลการค้นหา',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (_searchError != null)
                  Center(
                    child: Text(
                      _searchError!,
                      style: const TextStyle(fontSize: 18, color: Colors.red),
                    ),
                  ),
                if (_selectedUser != null)
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: Colors.grey[200],
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: CircleAvatar(
                                    radius: 45,
                                    backgroundImage: AssetImage(getGender(
                                        String.fromCharCodes(utf8
                                            .encode(_selectedUser!['gender'])),
                                        String.fromCharCodes(utf8.encode(
                                            _selectedUser!['role']
                                                ['role'])))))),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_selectedUser!['firstname']} ${_selectedUser!['lastname']} ',
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'เพศ: ${_selectedUser!['gender']}',
                                  style: const TextStyle(fontSize: 16),
                                ),
                                Text(
                                  'อายุ: ${calculateAge(_selectedUser!['birth_date']!)} ปี',
                                  style: const TextStyle(fontSize: 16),
                                ),
                                Text(
                                  'ID: ${_selectedUser!['id_account']}',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: () async {
                              await put_connection(
                                  id, _selectedUser!['id_account']);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'เชื่อมต่อกับ ${_selectedUser!['firstname']} ${_selectedUser!['lastname']} สำเร็จ',
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                  duration: const Duration(seconds: 2),
                                  backgroundColor: Colors.green,
                                ),
                              );

                              _idController.clear(); // เคลียร์ช่องค้นหา
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color.fromARGB(255, 130, 209, 132),
                              shape: const CircleBorder(),
                              padding: EdgeInsets.all(
                                  MediaQuery.of(context).size.width * 0.02),
                              minimumSize: Size(
                                  MediaQuery.of(context).size.width * 0.15,
                                  MediaQuery.of(context).size.width * 0.15),
                            ),
                            child: const Icon(Icons.link,
                                size: 40, color: Colors.white),
                          )
                        ],
                      ),
                    ),
                  )
                else if (_searchError == null)
                  Expanded(
                    child: Center(
                      child: Text(
                        'ยังไม่มีผลการค้นหา',
                        style: TextStyle(fontSize: 18, color: Colors.black),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
