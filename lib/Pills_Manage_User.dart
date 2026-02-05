//จัดการทานยาผู้สูงอายุ
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:pill_counting/Add_Pills.dart';
import 'package:pill_counting/Medication_history.dart';
import 'package:pill_counting/View_list_pills_user.dart';
import 'package:pill_counting/components/Service_App.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PillsManage extends StatefulWidget {
  const PillsManage({super.key});

  @override
  State<PillsManage> createState() => _PillsManageState();
}

class _PillsManageState extends State<PillsManage> {
  int id = 0;
  List<Map<String, dynamic>> dataCare = [];
  List<Map<String, dynamic>> dataUser = [];
  String role = "";
  @override
  void initState() {
    super.initState();
    fetchDataFromSharedPreferences();
  }

  Future<void> fetchDataFromSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      role = prefs.getString('role_name') ?? '';
    });
    final result = await fetchAccount(
      idToFind: prefs.getInt('id') ?? 0,
      idRole: prefs.getString('role_name') ?? '',
    );

    if (result['success']) {
      final dynamic fetchedData = result['data'];
      if (result['msg'] == 'success doctor') {
        setState(() {
          dataCare.addAll(fetchedData.cast<Map<String, dynamic>>());
          id = prefs.getInt('id') ?? 0;
        });
      }
      if (result['msg'] == 'success patient no doc') {
        setState(() {
          dataUser.addAll(fetchedData.cast<Map<String, dynamic>>());
          id = prefs.getInt('id') ?? 0;
        });
      }
    } else {}
  }

  Future<Map<String, dynamic>> fetchAccount({
    required int idToFind,
    required String idRole,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
            "${dotenv.env['path']}/api/account?id_role=${idRole.toString()}&id_to_find=${idToFind.toString()}"),
      );
      if (response.statusCode == 200) {
        final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));
        if (decodedResponse['status'] == 200) {
          return {
            'success': true,
            'data': decodedResponse['res'],
            'msg': decodedResponse['msg']
          };
        } else {
          return {'success': false, 'message': decodedResponse['msg']};
        }
      } else {
        return {
          'success': false,
          'message': 'HTTP Error: ${response.statusCode}'
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.pink,
        title: const Text(
          'จัดการทานยาผู้สูงอายุ',
          style: TextStyle(color: Colors.white),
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
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  const Text(
                    'รายการผู้สูงอายุ',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (dataCare.isNotEmpty && dataUser.isEmpty) //care
                Expanded(
                  child: ListView.builder(
                    itemCount: dataCare.length,
                    itemBuilder: (context, index) {
                      final user = dataCare[index];
                      return _buildUserCard(user);
                    },
                  ),
                )
              else if (dataCare.isEmpty && dataUser.isNotEmpty) //user
                Expanded(
                  child: ListView.builder(
                    itemCount: dataUser.length,
                    itemBuilder: (context, index) {
                      final user = dataUser[index];
                      return _buildUserCard(user);
                    },
                  ),
                )
              else if (dataCare.isEmpty && dataUser.isEmpty)
                if (role == 'caregiver')
                  const Text(
                    "กรุณาทำการเชื่อมต่อกับผู้สูงอายุ",
                    style: TextStyle(fontSize: 16),
                  )
                else if (role == 'user')
                  const Text(
                    "จัดการยาโดยผู้ดูแล",
                    style: TextStyle(fontSize: 16),
                  )
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    return Stack(
      children: [
        Card(
          elevation: 4,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.grey[200],
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CircleAvatar(
                              radius: 45,
                              backgroundImage: AssetImage(getGender(
                                  String.fromCharCodes(
                                      utf8.encode(user['gender'])),
                                  String.fromCharCodes(
                                      utf8.encode(user['role']['role'])))))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${user['firstname']} ${user['lastname']}',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'เพศ: ${user['gender']}',
                            style: const TextStyle(fontSize: 18),
                          ),
                          Text(
                            'อายุ: ${calculateAge(user['birth_date'])} ปี',
                            style: const TextStyle(fontSize: 18),
                          ),
                          Text(
                            'โทรศัพท์: ${user['phone']}',
                            style: const TextStyle(fontSize: 18),
                          ),
                          Text(
                            'ID: ${user['id_account']}',
                            style: const TextStyle(fontSize: 18),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12), // เพิ่มช่องว่างก่อนปุ่ม
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        backgroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => VileListPillsUser(
                                  idUser: user['id'])), // idUser: user['id']
                        );
                      },
                      child: const Row(
                        children: [
                          Icon(Icons.search, color: Colors.white),
                          SizedBox(width: 8),
                          Text("ดูรายการยา",
                              style:
                                  TextStyle(fontSize: 16, color: Colors.white)),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) =>
                                  AddPills(idUser: user['id'])),
                        );
                      },
                      child: const Row(
                        children: [
                          Icon(Icons.medical_services, color: Colors.white),
                          SizedBox(width: 8),
                          Text("เพิ่มรายการยา",
                              style:
                                  TextStyle(fontSize: 16, color: Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 16,
          right: 8,
          child: IconButton(
            icon: const Icon(Icons.access_time, color: Colors.black54, size: 32),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => MedicationHistory(
                          userId: user['id'] != null
                              ? int.parse(user['id'].toString())
                              : 0,
                          userRole: String.fromCharCodes(
                              utf8.encode(user['role']['role'])),
                        )),
              );
            },
          ),
        ),
      ],
    );
  }
}
