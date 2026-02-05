import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:pill_counting/components/Service_App.dart';

class PillsList extends StatefulWidget {
  const PillsList({super.key});

  @override
  State<PillsList> createState() => _PillsListDemo();
}

class _PillsListDemo extends State<PillsList> {
  List<dynamic> pills = [];

  Future<void> getpills() async {
    try {
      final response =
          await http.get(Uri.parse("${dotenv.env['path']}/api/pills"));

      final decodedResponse =
          jsonDecode(utf8.decode(response.bodyBytes)); // แปลงข้อมูล UTF-8
      if (decodedResponse["status"] != 200) {
        print("Error: API returned error status");
        return;
      }

      setState(() {
        pills.addAll(decodedResponse["res"]); // เพิ่มข้อมูลใน pills
        print(pills);
      });
    } catch (e) {
      print(e);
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
          'รายการเม็ดยา',
          style: TextStyle(fontSize: 24, color: Colors.white),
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

        ListView.builder(
          itemCount: pills.length,
          itemBuilder: (context, index) {
            final pill = pills[index];
            final imagePath =
                'assets/images/${pill['pills_name']}.jpg'; // ใช้ชื่อภาพจาก JSON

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
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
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
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pill['pills_name'],
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                buildTextRich('สรรพคุณ:', pill['properties']),
                                buildTextRich(
                                    'วิธีรับประทาน:',
                                    '${pill['meal_time']} '
                                        '${pill['pills_take']} เม็ด'),
                                buildTextRich(
                                    'วันละ:', '${pill['times_per_day']} ครั้ง'),
                                buildTextRich(
                                    'เวลาที่ต้องทาน:', pill['time_take']),
                                buildTextRich('หมายเหตุ:', pill['annotation']),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Colors.grey,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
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
