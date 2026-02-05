import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:pill_counting/components/Service_App.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class DisconnectUser extends StatefulWidget {
  const DisconnectUser({super.key});

  @override
  State<DisconnectUser> createState() => _DisconnectUserState();
}

class _DisconnectUserState extends State<DisconnectUser> {
  int id = 0;
  List<Map<String, dynamic>> dataCare = [];
  Map<String, double> cardOpacity = {};

  @override
  void initState() {
    super.initState();
    fetchDataFromSharedPreferences().then((_) {
      setState(() {
        for (var user in dataCare) {
          cardOpacity[user['id_account']] =
              1.0; // ตั้งค่าเริ่มต้น opacity เป็น 1.0 (มองเห็นเต็ม)
        }
      });
    });
  }

  Future<void> fetchDataFromSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final result = await fetchAccount(
      idToFind: prefs.getString('role_name') == 'caregiver'
          ? prefs.getInt('id') ?? 0
          : prefs.getInt('id_care') ?? 0,
      idRole: prefs.getString('role_name') ?? '',
    );

    if (result['success']) {
      final List<dynamic> fetchedData = result['data'];
      setState(() {
        dataCare.addAll(fetchedData.cast<Map<String, dynamic>>());
        id = prefs.getInt('id') ?? 0;
      });
    } else {
      print('Error fetching data: ${result['message']}');
    }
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
          return {'success': true, 'data': decodedResponse['res']};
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

  Future<void> unlinkUser(int id, String idAccount) async {
    try {
      final response = await http.put(
        Uri.parse("${dotenv.env['path']}/api/account/unlink"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id': id, 'id_account': idAccount}),
      );

      final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));
      if (decodedResponse["status"] == 200) {
        final user =
            dataCare.firstWhere((user) => user['id_account'] == idAccount);

        setState(() {
          cardOpacity[idAccount] = 0.0; // เริ่มทำการจางหาย
        });

        Future.delayed(const Duration(milliseconds: 200), () {
          setState(() {
            dataCare.removeWhere((user) => user['id_account'] == idAccount);
            cardOpacity.remove(idAccount);
          });
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'ยกเลิกการเชื่อมต่อกับ ${user['firstname']} ${user['lastname']} สำเร็จ',
              style: const TextStyle(fontSize: 16),
            ),
            duration: const Duration(seconds: 3),
            backgroundColor: Colors.redAccent,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'เกิดข้อผิดพลาด: ${decodedResponse["message"] ?? "ไม่ทราบสาเหตุ"}'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาด: $e'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.pink,
        title: const Text(
          'ผู้ใช้งานที่ดูแลอยู่',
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
              if (dataCare.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      "กรุณาทำการเชื่อมต่อกับผู้สูงอายุ",
                      style: TextStyle(fontSize: 1833),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: dataCare.length,
                    itemBuilder: (context, index) {
                      final user = dataCare[index];
                      return _buildUserCard(user);
                    },
                  ),
                ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300), // ตั้งเวลาอนิเมชัน
      opacity: cardOpacity[user['id_account']] ?? 1.0,
      child: Card(
        elevation: 4,
        margin: const EdgeInsets.symmetric(vertical: 8),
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
                            String.fromCharCodes(utf8.encode(user['gender'])),
                            String.fromCharCodes(
                                utf8.encode(user['role']['role'])))))),
              ),
              const SizedBox(width: 16),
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
              ElevatedButton(
                onPressed: () {
                  // แสดง dialog เพื่อยืนยันการยกเลิกการเชื่อมต่อ
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text(
                          'ยืนยันการยกเลิก',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        content: Text(
                          'คุณต้องการยกเลิกการเชื่อมต่อกับ \n${user['firstname']} ${user['lastname']} หรือไม่?',
                          style: TextStyle(fontSize: 18),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).pop(); // ยกเลิก dialog
                            },
                            child: const Text(
                              'ยกเลิก',
                              style:
                                  TextStyle(fontSize: 18, color: Colors.green),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context)
                                  .pop(); // ปิด dialog ก่อนเรียก unlinkUser
                              unlinkUser(id, user['id_account']);
                            },
                            child: const Text(
                              'ยืนยัน',
                              style: TextStyle(fontSize: 18, color: Colors.red),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(227, 255, 37, 37),
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(12),
                ),
                child:
                    const Icon(Icons.link_off, size: 40, color: Colors.white),
              )
            ],
          ),
        ),
      ),
    );
  }
}
