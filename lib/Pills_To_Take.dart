import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:pill_counting/Camera_To_Database.dart';
import 'package:pill_counting/components/Service_App.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PillsToTake extends StatefulWidget {
  const PillsToTake({super.key});

  @override
  State<PillsToTake> createState() => _PillsToTake();
}

class _PillsToTake extends State<PillsToTake> {
  List<dynamic> pills = [];

  Future<void> getpills() async {
    try {
      final pref = await SharedPreferences.getInstance();
      final response = await http.get(Uri.parse(
          "${dotenv.env['path']}/api/account/user_to_pills?id=${pref.getInt("id")}"));
      final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));
      if (decodedResponse["status"] != 200) {
        print("Error: API returned error status");
        return;
      }
      setState(() {
        pills.addAll(decodedResponse["res"]);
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
          'ยาที่ต้องรับประทาน',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.3,
              child: Image.asset(
                'assets/images/background.webp',
                fit: BoxFit.cover,
              ),
            ),
          ),
          pills.isEmpty
              ? const Center(
                  child: Text(
                    'ไม่พบรายการยาที่ต้องรับประทาน',
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : ListView.builder(
                  itemCount: pills.length,
                  itemBuilder: (context, index) {
                    final pill = pills[index];
                    final pillInfo = pill['Pills'];
                    final imagePath =
                        'assets/images/${pillInfo['pills_name']}.jpg';

                    return Stack(
                      children: [
                        Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16.0, vertical: 8.0),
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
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
                              Text(
                                pillInfo['pills_name'],
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text('สรรพคุณ: ${pillInfo['properties']}'),
                              Text(
                                  'วิธีรับประทาน: ${pillInfo['meal_time']} ${pillInfo['pills_take']} เม็ด'),
                              Text(
                                  'เช้า: ${pill['morning_time'] != null ? formatTime(pill['morning_time']) : '-'}'),
                              Text(
                                  'กลางวัน: ${pill['noon_time'] != null ? formatTime(pill['noon_time']) : '-'}'),
                              Text(
                                  'เย็น: ${pill['evening_time'] != null ? formatTime(pill['evening_time']) : '-'}'),
                              Text(
                                  'ก่อนนอน: ${pill['sleep_time'] != null ? formatTime(pill['sleep_time']) : '-'}'),
                              const SizedBox(height: 8),
                              Center(
                                child: Text(
                                  'คงเหลือ: ${pill['day_count']} วัน',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => CameraToDatabase(
                                          expectedPillName:
                                              pillInfo['pills_name'],
                                          expectedPillCount:
                                              pillInfo['pills_take'],
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.camera_alt,
                                    size: 30,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'ถ่ายรูปและกินยา',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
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
                        ),
                        Positioned(
                          right: 24,
                          top: 12,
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
                    );
                  },
                ),
        ],
      ),
    );
  }
}
