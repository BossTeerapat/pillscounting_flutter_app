import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:pill_counting/components/Service_App.dart';

class VileListPillsUser extends StatefulWidget {
  final int idUser;
  const VileListPillsUser({super.key, required this.idUser});

  @override
  State<VileListPillsUser> createState() => _VileListPillsUser();
}

class _VileListPillsUser extends State<VileListPillsUser> {
  List<dynamic> pills = [];

  Future<void> getpills() async {
    try {
      final response = await http.get(Uri.parse(
          "${dotenv.env['path']}/api/account/user_to_pills?id=${widget.idUser}"));

      final decodedResponse =
          jsonDecode(utf8.decode(response.bodyBytes)); // แปลงข้อมูล UTF-8

      if (decodedResponse["status"] != 200) {
        print("Error: API returned error status");
        return;
      }

      setState(() {
        pills = decodedResponse["res"]; // โหลดข้อมูลใหม่
      });
    } catch (e) {
      print(e);
    }
  }

  Future<void> deletePill(int pillId) async {
    try {
      final response = await http.delete(
        Uri.parse("${dotenv.env['path']}/api/account/user_to_pills"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"id": pillId}),
      );

      if (response.statusCode == 200) {
        // ลบสำเร็จ โหลดข้อมูลใหม่
        getpills();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'ลบรายการยาสำเร็จ!',
              style: TextStyle(fontSize: 16, color: Colors.white),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        throw Exception("ลบไม่สำเร็จ: ${response.body}");
      }
    } catch (e) {
      print("Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'เกิดข้อผิดพลาด: $e',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    getpills();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.pink,
        title: const Text(
          'ยาที่ต้องรับประทาน',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
      ),
      body: Stack(children: [
        Positioned.fill(
          child: Opacity(
            opacity: 0.3,
            child: Image.asset(
              'assets/images/background.webp',
              fit: BoxFit.cover,
            ),
          ),
        ),
        ListView.builder(
          itemCount: pills.length,
          itemBuilder: (context, index) {
            final pill = pills[index];
            final pillInfo = pill['Pills'];
            final imagePath = 'assets/images/${pillInfo['pills_name']}.jpg';
            final pillId = pill['id']; // ดึง ID ของยา

            return Container(
              margin:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start, // จัดข้อความชิดซ้าย
                children: [
                  Center(
                    // ครอบรูปภาพให้จัดกึ่งกลาง
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FullScreenImagePage(
                              imagePath: imagePath,
                              tag: 'hero_$index',
                            ),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16.0),
                        child: Image.asset(
                          imagePath,
                          width: 152,
                          height: 152,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start, // จัดข้อความชิดซ้าย
                    children: [
                      Text(
                        pillInfo['pills_name'],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      buildTextRich('สรรพคุณ:', pillInfo['properties']),
                      buildTextRich('วิธีรับประทาน:',
                          '${pillInfo['meal_time']} ${pillInfo['pills_take']} เม็ด'),
                      buildTextRich(
                          'เช้า:',
                          pill['morning_time'] != null
                              ? '${formatTime(pill['morning_time'])} น.'
                              : '-'),
                      buildTextRich(
                          'กลางวัน:',
                          pill['noon_time'] != null
                              ? '${formatTime(pill['noon_time'])} น.'
                              : '-'),
                      buildTextRich(
                          'เย็น:',
                          pill['evening_time'] != null
                              ? '${formatTime(pill['evening_time'])} น.'
                              : '-'),
                      buildTextRich(
                          'ก่อนนอน:',
                          pill['sleep_time'] != null
                              ? '${formatTime(pill['sleep_time'])} น.'
                              : '-'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'คงเหลือ: ${pill['day_count']} วัน',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: const Text(
                                'ยืนยันการลบ',
                                style: TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                              content: const Text(
                                'คุณต้องการลบรายการยานี้หรือไม่?',
                                style: TextStyle(fontSize: 18),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                  },
                                  child: const Text(
                                    'ยกเลิก',
                                    style: TextStyle(
                                        fontSize: 18, color: Colors.green),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    deletePill(pillId);
                                  },
                                  child: const Text(
                                    'ลบ',
                                    style: TextStyle(
                                        fontSize: 18, color: Colors.red),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                      icon: const Icon(
                        Icons.delete,
                        size: 30,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'ลบรายการยา',
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(
                            vertical: 15, horizontal: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ]),
    );
  }
}
