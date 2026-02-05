import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:pill_counting/components/Service_App.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      final pref = await SharedPreferences.getInstance();
      final response = await http.get(Uri.parse(
          "${dotenv.env['path']}/api/account/user_to_pills?id=${pref.getInt("id")}"));

      final decodedResponse =
          jsonDecode(utf8.decode(response.bodyBytes)); // แปลงข้อมูล UTF-8

      if (decodedResponse["status"] != 200) {
        print("Error: API returned error status");
        return;
      }

      setState(() {
        pills.addAll(decodedResponse["res"]); // เพิ่มข้อมูลใน pills
        print('pills: ${pills}');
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
              style: TextStyle(color: Colors.white),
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
          ListView.builder(
            itemCount: pills.length,
            itemBuilder: (context, index) {
              final pill = pills[index];
              final pillInfo = pill['Pills'];
              final imagePath = 'assets/images/${pillInfo['pills_name']}.jpg';
              final pillId = pill['id'];
              return PillCard(
                pillId: pillId,
                pillData: pill, // ส่งข้อมูล pill ทั้งหมด (รวมเวลาทาน)
                pillInfo: pillInfo,
                imagePath: imagePath,
                onDelete: (int id) {
                  // เมื่อ animation จบแล้วให้เรียกฟังก์ชันลบ API
                  deletePill(id);
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class PillCard extends StatefulWidget {
  final int pillId;
  final dynamic
      pillData; // ข้อมูล pill ที่มีเวลาทาน (เช้า, กลางวัน, เย็น, ก่อนนอน)
  final dynamic pillInfo;
  final String imagePath;
  final Function(int) onDelete;

  const PillCard({
    Key? key,
    required this.pillId,
    required this.pillData,
    required this.pillInfo,
    required this.imagePath,
    required this.onDelete,
  }) : super(key: key);

  @override
  _PillCardState createState() => _PillCardState();
}

class _PillCardState extends State<PillCard> {
  double _opacity = 1.0;
  bool _isDeleting = false;

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('ยืนยันการลบ'),
          content: const Text('คุณต้องการลบรายการยานี้หรือไม่?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('ยกเลิก'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _startDeleteAnimation();
              },
              child: const Text(
                'ลบ',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  void _startDeleteAnimation() {
    if (!_isDeleting) {
      setState(() {
        _opacity = 0.0;
        _isDeleting = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _opacity,
      duration: const Duration(milliseconds: 500),
      onEnd: () {
        if (_isDeleting) {
          widget.onDelete(widget.pillId);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // รูปภาพยา
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FullScreenImagePage(
                      imagePath: widget.imagePath,
                      tag: 'hero_${widget.pillId}',
                    ),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.0),
                child: Image.asset(
                  widget.imagePath,
                  width: 152,
                  height: 152,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // รายละเอียดยา
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.pillInfo['pills_name'],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'สรรพคุณ: ${widget.pillInfo['properties']}',
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
                Text(
                  'เวลาทาน: ${widget.pillInfo['meal_time']}',
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
                Text(
                  'ทานครั้งละ: ${widget.pillInfo['pills_take']} เม็ด',
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
                Text(
                  'เช้า: ${widget.pillData['morning_time'] != null ? '${formatTime(widget.pillData['morning_time'])} น.' : '-'}',
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
                Text(
                  'กลางวัน: ${widget.pillData['noon_time'] != null ? '${formatTime(widget.pillData['noon_time'])} น.' : '-'}',
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
                Text(
                  'เย็น: ${widget.pillData['evening_time'] != null ? '${formatTime(widget.pillData['evening_time'])} น.' : '-'}',
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
                Text(
                  'ก่อนนอน: ${widget.pillData['sleep_time'] != null ? '${formatTime(widget.pillData['sleep_time'])} น.' : '-'}',
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                ),
              ],
            ),
            const SizedBox(height: 15),
            // ปุ่มลบรายการยา
            ElevatedButton.icon(
              onPressed: _confirmDelete,
              icon: const Icon(
                Icons.delete,
                size: 30,
                color: Colors.white,
              ),
              label: const Text(
                'ลบรายการยา',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding:
                    const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
