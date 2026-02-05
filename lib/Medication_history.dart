import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pill_counting/components/Service_App.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MedicationHistory extends StatefulWidget {
  final int? userId;
  final String userRole;
  const MedicationHistory({Key? key, this.userId, required this.userRole})
      : super(key: key);

  @override
  _MedicationHistoryState createState() => _MedicationHistoryState();
}

class _MedicationHistoryState extends State<MedicationHistory> {
  // true: กรอง status = 1, false: กรอง status = 0
  bool _filterStatus = false;

  Future<List<dynamic>> fetchMedicationHistory() async {
    final response =
        await http.get(Uri.parse("${dotenv.env['path']}/api/upload"));

    final decodedBody = utf8.decode(response.bodyBytes);
    print("Response role: ${widget.userRole}");

    if (response.statusCode == 200) {
      final jsonBody = jsonDecode(decodedBody);
      final List<dynamic> allData = jsonBody['res'];

      if (jsonBody['status'] == 200) {
        int? userId;

        if (widget.userId == null) {
          final prefs = await SharedPreferences.getInstance();
          userId = prefs.getInt('id');
        } else {
          userId = widget.userId;
        }

        final filteredData = allData.where((item) {
          return item['status'] == (_filterStatus ? 1 : 0) &&
              item['acc_id'] == userId;
        }).toList();

        // เรียงลำดับจากใหม่ -> เก่า (ใช้ DateTime.parse() แปลงวันที่ก่อน sort)
        filteredData.sort((a, b) => DateTime.parse(b['createAt'])
            .compareTo(DateTime.parse(a['createAt'])));

        return filteredData;
      } else {
        throw Exception("เกิดข้อผิดพลาด: ${jsonBody['msg']}");
      }
    } else {
      throw Exception("ไม่สามารถโหลดข้อมูลได้");
    }
  }

  Future<Map<String, dynamic>> deleteImage(String filename) async {
    final Uri url =
        Uri.parse('${dotenv.env['path']}/api/upload?filename=$filename');

    try {
      final response = await http.delete(url);

      if (response.statusCode == 200) {
        return json.decode(
            response.body); // { "msg": "remove file success", "status": 200 }
      } else {
        return json.decode(response.body); // { "msg": "Error", "status": 500 }
      }
    } catch (error) {
      return {"msg": "Failed to connect to server", "status": 500};
    }
  }

  Future<bool> showDeleteConfirmationDialog(BuildContext context) async {
    return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("ยืนยันการลบ"),
            content: const Text("คุณแน่ใจหรือไม่ว่าต้องการลบรูปภาพนี้?"),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(false); // ไม่ลบ
                },
                child: const Text("ยกเลิก"),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(true); // ยืนยันการลบ
                },
                child: const Text("ลบ", style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ) ??
        false; // ถ้ากดออกจาก Dialog ให้คืนค่า false
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.pink,
        title: const Text(
          'ประวัติถ่ายภาพยา',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          // วาง switch ให้อยู่ตรงกลาง
          if (widget.userRole == 'user')
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: _filterStatus,
                    onChanged: (value) {
                      setState(() {
                        _filterStatus = value;
                      });
                    },
                    activeColor: Colors.green,
                    inactiveThumbColor: Colors.blue,
                    inactiveTrackColor: Colors.blue[200],
                  ),
                  Text(
                    _filterStatus ? "ประวัติการทานยา" : "ประวัติการนับเม็ดยา",
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: fetchMedicationHistory(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (snapshot.hasData) {
                  final medications = snapshot.data!;

                  // ✅ ถ้าไม่มีข้อมูล ให้แสดง "ไม่มีประวัติการถ่ายภาพ" ตรงกลางจอ
                  if (medications.isEmpty) {
                    return const Center(
                      child: Text(
                        'ไม่มีประวัติการถ่ายภาพ',
                        style: TextStyle(fontSize: 18, color: Colors.black),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: medications.length,
                    itemBuilder: (context, index) {
                      final medication = medications[index];
                      final pills = medication['Pills'];

                      DateTime dateTime = DateTime.parse(medication['createAt'])
                          .add(Duration(hours: 7));

                      String formattedDate =
                          DateFormat("dd/MM/yyyy เวลา HH:mm น.")
                              .format(dateTime);

                      // เลือก folder ตาม status
                      String baseImageUrl = "";
                      if (medication['status'] == 1) {
                        baseImageUrl = "${dotenv.env['path']}/pills_to_eat";
                      } else {
                        // หาก status เป็น 0 ให้ใช้ folder ที่เก็บรูปสำหรับนับเม็ดยา
                        baseImageUrl = "${dotenv.env['path']}/pills_counting";
                      }

                      // สร้าง URL ของรูป
                      String imageUrl = "";
                      if (medication['imgPath'] != null &&
                          medication['imgPath'].toString().isNotEmpty) {
                        imageUrl = "$baseImageUrl/${medication['imgPath']}";
                        // Debug: แสดง Raw URL
                        print(
                            "Raw Image URL (status ${medication['status']}): $imageUrl");
                      }
                      // เข้ารหัส URL ให้ถูกต้อง
                      final String encodedImageUrl = Uri.encodeFull(imageUrl);
                      print(
                          "Encoded Image URL (status ${medication['status']}): $encodedImageUrl");

                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  // แสดงรูปภาพถ้ามี encodedImageUrl
                                  encodedImageUrl.isNotEmpty
                                      ? GestureDetector(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) =>
                                                    FullScreenImageNetwork(
                                                  imagePath: encodedImageUrl,
                                                  tag:
                                                      "hero-${medication['imgPath']}",
                                                ),
                                              ),
                                            );
                                          },
                                          child: Hero(
                                            tag:
                                                "hero-${medication['imgPath']}",
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Image.network(
                                                encodedImageUrl,
                                                width: 100,
                                                height: 100,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error,
                                                    stackTrace) {
                                                  return Container(
                                                    width: 100,
                                                    height: 100,
                                                    color: Colors.grey[200],
                                                    child: const Icon(
                                                      Icons.error,
                                                      color: Colors.red,
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                        )
                                      : Container(
                                          width: 100,
                                          height: 100,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            color: Colors.grey[200],
                                          ),
                                        ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pills['pills_name'] ?? 'ไม่มีชื่อยา',
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Icon(Icons.turned_in,
                                                size: 16, color: Colors.black),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                "คุณสมบัติ: ${pills['properties'] ?? '-'}",
                                                style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.black),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        // แสดงจำนวนเม็ดยาที่รับประทาน เฉพาะเมื่อ status == 1
                                        if (medication['status'] == 1)
                                          Row(
                                            children: [
                                              const Icon(
                                                  Icons.medication_outlined,
                                                  size: 16,
                                                  color: Colors.black),
                                              const SizedBox(width: 4),
                                              Text(
                                                "รับประทาน: ${pills['pills_take'] ?? '-'} เม็ด",
                                                style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.black),
                                              ),
                                            ],
                                          ),

                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            const Icon(Icons.access_time,
                                                size: 16, color: Colors.black),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                formattedDate,
                                                style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.black),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              // แสดงสถานะ "รับประทานแล้ว" เฉพาะ status == 1
                              if (medication['status'] == 1)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 6, horizontal: 12),
                                  margin: const EdgeInsets.only(top: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.green, // สีพื้นหลังเขียว
                                    borderRadius: BorderRadius.circular(
                                        8), // ทำให้เป็นมุมโค้ง
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    "รับประทานแล้ว",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white, // สีตัวอักษรขาว
                                    ),
                                  ),
                                ),

                              // ปุ่มลบรูปภาพ (แสดงเฉพาะ status = 0)
                              if (encodedImageUrl.isNotEmpty &&
                                  medication['status'] == 0)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: () async {
                                      bool confirmDelete =
                                          await showDeleteConfirmationDialog(
                                              context);
                                      if (confirmDelete) {
                                        final response = await deleteImage(
                                            medication['imgPath']);
                                        if (response['status'] == 200) {
                                          setState(
                                              () {}); // รีเฟรชหน้าหลังจากลบสำเร็จ
                                        } else {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    "เกิดข้อผิดพลาด: ${response['msg']}")),
                                          );
                                        }
                                      }
                                    },
                                    icon: const Icon(Icons.delete,
                                        color: Colors.white),
                                    label: const Text("ลบรูปภาพ",
                                        style: TextStyle(
                                            fontSize: 14, color: Colors.white)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                } else {
                  return SizedBox.expand(
                    child: Center(
                      child: Text(
                        'ยังไม่มีประวัติการทานยา',
                        style: TextStyle(fontSize: 18, color: Colors.black),
                      ),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
