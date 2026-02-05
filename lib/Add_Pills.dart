import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:pill_counting/components/Service_App.dart';

class AddPills extends StatefulWidget {
  final int idUser;
  const AddPills({
    super.key,
    required this.idUser,
  });

  @override
  State<AddPills> createState() => _AddPillsState();
}

class _AddPillsState extends State<AddPills> {
  final Map<String, int> _medicationCounters = {};
  final List<int> idPill = [];
  final Map<String, Map<String, TimeOfDay?>> _medicationTimes = {};
  Map<String, bool> selectedMedications = {};
  List<dynamic> pills = [];

  Future<List<dynamic>> getPills() async {
    try {
      final response =
          await http.get(Uri.parse("${dotenv.env['path']}/api/user_to_pills"));
      final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));
      if (decodedResponse["status"] != 200) {
        throw Exception("Error: API returned error status");
      }
      return decodedResponse["res"];
    } catch (e) {
      throw Exception("Failed to fetch pills: $e");
    }
  }

  Map<String, String> timePeriodMap = {
    "เช้า": "morning_time",
    "กลางวัน": "noon_time",
    "เย็น": "evening_time",
    "ก่อนนอน": "sleep_time"
  };

  List<Map<String, dynamic>> convertMedicationTimes(
      Map<String, Map<String, TimeOfDay?>> medicationTimes) {
    List<Map<String, dynamic>> formattedData = [];

    medicationTimes.forEach((medication, times) {
      Map<String, dynamic> timeData = {
        "pills_name": medication,
        "morning_time": "",
        "noon_time": "",
        "evening_time": "",
        "sleep_time": ""
      };

      times.forEach((period, timeOfDay) {
        String? jsonKey =
            timePeriodMap[period]; // แปลงชื่อช่วงเวลาเป็นคีย์ JSON

        if (jsonKey != null && timeOfDay != null) {
          // แปลง TimeOfDay เป็น ISO8601 Format (ตัวอย่าง: "2025-02-14T08:00:00.000Z")
          DateTime now = DateTime.now().toUtc(); // ใช้เวลา UTC
          DateTime dateTime = DateTime.utc(
              now.year, now.month, now.day, timeOfDay.hour, timeOfDay.minute);

          timeData[jsonKey] = dateTime.toIso8601String();
          print("เวลาแปลงก่อนส่งไป API: ${dateTime.toIso8601String()}");
        }
      });

      formattedData.add(timeData);
    });

    return formattedData;
  }

  Map<String, Map<String, TimeOfDay?>> filterMedicationTimes(
      Map<String, Map<String, TimeOfDay?>> medicationTimes) {
    // คัดลอกข้อมูลเพื่อไม่ให้แก้ไขค่าเดิม
    Map<String, Map<String, TimeOfDay?>> filtered = {};

    medicationTimes.forEach((medication, times) {
      // กรองเฉพาะช่วงเวลาที่ไม่ใช่ null
      Map<String, TimeOfDay?> nonNullTimes = {
        for (var entry in times.entries)
          if (entry.value != null) entry.key: entry.value
      };

      // ถ้ายังมีช่วงเวลาหลงเหลืออยู่ ให้เพิ่มลงในผลลัพธ์
      if (nonNullTimes.isNotEmpty) {
        filtered[medication] = nonNullTimes;
      }
    });

    return filtered;
  }

  List<Map<String, dynamic>> convertMedicationTimesWithId(
      Map<String, Map<String, TimeOfDay?>> medicationTimes,
      List<int> idPill,
      Map<String, int> medicationCounters) {
    List<Map<String, dynamic>> formattedData = [];
    

    int index = 0; // ใช้ index เพื่อ match idPill กับยา
    medicationTimes.forEach((medication, times) {
      if (index >= idPill.length) return; // ป้องกัน index out of range

      Map<String, dynamic> timeData = {
        "id_pills": idPill[index], // ใช้ idPill ที่ match กับชื่อยา
        "morning_time": "",
        "noon_time": "",
        "evening_time": "",
        "sleep_time": "",
        "day_count": medicationCounters[medication] ??
            1 // ถ้าไม่มีค่าจะใช้ค่า default = 1
      };

      times.forEach((period, timeOfDay) {
        String? jsonKey =
            timePeriodMap[period]; // แปลงชื่อช่วงเวลาเป็น JSON key

        if (jsonKey != null && timeOfDay != null) {
          DateTime now = DateTime.now();
          DateTime dateTime = DateTime(
              now.year, now.month, now.day, timeOfDay.hour, timeOfDay.minute);
          timeData[jsonKey] = dateTime.toIso8601String();
        }
      });

      formattedData.add(timeData);
      index++; // เพิ่ม index สำหรับ idPill
    });
    print('formattedData --> $formattedData');
    return formattedData;
  }

  Future<void> addPills() async {
    _medicationCounters.removeWhere((key, value) => value == 0);

    Map<String, dynamic> requestBody = {
      "id_user": widget.idUser,
      "data": convertMedicationTimesWithId(
          _medicationTimes, idPill, _medicationCounters)
    };
    print('requestBody --> ${requestBody}');

    try {
      final response = await http.post(
        Uri.parse("${dotenv.env['path']}/api/account/user_to_pills"),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 201) {
        print("✅ เพิ่มยาเรียบร้อย: ${response.body}");
      } else {
        print("❌ ผิดพลาด: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      print("⚠️ ข้อผิดพลาดในการเชื่อมต่อ API: $e");
    }
  }

  Future<void> deletePill(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("${dotenv.env['path']}/api/user_to_pills"),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
      );
      final decodedResponse = jsonDecode(response.body);
      if (decodedResponse["status"] != 200) {
        throw Exception("Failed to delete pill: ${decodedResponse['message']}");
      }
    } catch (e) {
      throw Exception("Error deleting pill: $e");
    }
  }

  Future<void> getpills() async {
    try {
      final response =
          await http.get(Uri.parse("${dotenv.env['path']}/api/pills"));

      final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));
      if (decodedResponse["status"] != 200) {
        print("Error: API returned error status");
        return;
      }

      setState(() {
        pills = decodedResponse["res"];
        for (var pill in pills) {
          _medicationCounters[pill['pills_name']] = 1;
          _medicationTimes[pill['pills_name']] = {
            'เช้า': null,
            'กลางวัน': null,
            'เย็น': null,
            'ก่อนนอน': null,
          };
        }
        print('this is id  ${pills}');
      });
    } catch (e) {
      print(e);
    }
  }

  // เพิ่ม getter สำหรับตรวจสอบว่าเงื่อนไขครบหรือไม่
  bool get canSave {
    // หากยังไม่มีการเลือกยาเลย (idPill ว่าง) ให้ return false
    if (idPill.isEmpty) return false;

    // ตรวจสอบสำหรับยาที่ถูกเลือก (selectedMedications == true)
    for (String medication in selectedMedications.keys) {
      if (selectedMedications[medication] == true) {
        // หากใน _medicationTimes สำหรับยานั้นไม่มีการเลือกเวลาเลย ให้ return false
        final times = _medicationTimes[medication];
        if (times == null || times.values.every((time) => time == null)) {
          return false;
        }
      }
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    getpills();
  }

  void _increment(String medication) {
    setState(() {
      _medicationCounters[medication] = _medicationCounters[medication]! + 1;
    });
  }

  void _decrement(String medication) {
    setState(() {
      if (_medicationCounters[medication]! > 0) {
        _medicationCounters[medication] = _medicationCounters[medication]! - 1;
      }
    });
  }

  Future<void> _selectTime(
      BuildContext context, String medication, String timePeriod) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    print('picked ----> $picked');
    print('_medicationTimes ----> $_medicationTimes');
    if (picked != null) {
      setState(() {
        // ตรวจสอบว่ายามีอยู่ใน _medicationTimes หรือยัง
        _medicationTimes[medication] ??= {};

        // อัปเดตค่าเวลา
        _medicationTimes[medication]![timePeriod] = picked;

        // กรองค่าที่ไม่ใช่ null อัตโนมัติ
        _medicationTimes.removeWhere((key, value) {
          value.removeWhere((k, v) => v == null); // ลบช่วงเวลาที่เป็น null
          return value.isEmpty; // ลบยาที่ไม่มีช่วงเวลาเหลืออยู่
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.pink,
        title: const Text(
          'จัดการการกินยา',
          style: TextStyle(fontSize: 22, color: Colors.white),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/background.webp'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Colors.white.withOpacity(0.3), // ปรับความจาง (0.0-1.0)
              BlendMode.dstATop,
            ),
          ),
        ),
        child: ListView(
          children: pills.map((pill) {
            String medicationName = pill["pills_name"];
            final imagePath = 'assets/images/${pill['pills_name']}.jpg';
            final medicId = pill['id'];
            bool isSelected = selectedMedications[medicationName] ?? false;
            // ดึงค่า time_take ที่เป็น string แล้วแยกออกเป็น list
            final List<String> recommendedTimes =
                (pill["time_take"] as String?)?.split(" ") ?? [];

            return Card(
              margin: const EdgeInsets.all(8.0),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ส่วนหัวของการ์ด (ชื่อยา + checkbox)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            medicationName,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Checkbox(
                          value: isSelected,
                          onChanged: (bool? value) {
                            setState(() {
                              if (value == true) {
                                idPill.add(medicId); // เพิ่ม id ของยา
                              } else {
                                idPill.remove(medicId); // เอา id ของยาออก
                              }
                              selectedMedications[medicationName] = value!;
                            });
                            print("✅ เลือกยา: $idPill");
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Opacity(
                      opacity: isSelected ? 1.0 : 0.5,
                      child: IgnorePointer(
                        ignoring: !isSelected,
                        child: Column(
                          children: [
                            // แสดงรายละเอียดภาพและคุณสมบัติของยา
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    if (isSelected) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              FullScreenImagePage(
                                            imagePath: imagePath,
                                            tag: imagePath,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: Hero(
                                    tag: imagePath,
                                    child: Image.asset(
                                      imagePath,
                                      width: 110,
                                      height: 110,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return const Icon(
                                            Icons.image_not_supported);
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    '${pill['properties']}',
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // ส่วนเลือกช่วงเวลาและจำนวนวัน
                            ExpansionTile(
                              title: const Text('เลือกช่วงเวลา',
                                  style: TextStyle(fontSize: 18)),
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ...['เช้า', 'กลางวัน', 'เย็น', 'ก่อนนอน']
                                        .map((timePeriod) {
                                      final selectedTime =
                                          _medicationTimes[medicationName]
                                              ?[timePeriod];
                                      return CheckboxListTile(
                                        title: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                recommendedTimes
                                                        .contains(timePeriod)
                                                    ? "$timePeriod (แนะนำ👍)"
                                                    : timePeriod,
                                              ),
                                            ),
                                            if (selectedTime != null)
                                              Text(
                                                ' ${selectedTime.format(context)}',
                                                style: const TextStyle(
                                                    color: Colors.blue,
                                                    fontWeight:
                                                        FontWeight.bold),
                                              ),
                                          ],
                                        ),
                                        value: selectedTime != null,
                                        onChanged: (bool? value) {
                                          if (value == true) {
                                            _selectTime(context, medicationName,
                                                timePeriod);
                                          } else {
                                            setState(() {
                                              _medicationTimes[medicationName]![
                                                  timePeriod] = null;
                                            });
                                          }
                                        },
                                      );
                                    }).toList(),
                                  ],
                                ),
                                Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove,
                                            size: 40, color: Colors.red),
                                        onPressed: isSelected
                                            ? () => _decrement(medicationName)
                                            : null,
                                      ),
                                      Text(
                                        '${_medicationCounters[medicationName] ?? 1} วัน',
                                        style: const TextStyle(fontSize: 18),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.add,
                                            size: 40, color: Colors.green),
                                        onPressed: isSelected
                                            ? () => _increment(medicationName)
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SizedBox(
          width: double.infinity,
          height: 60,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            // ปุ่มจะถูก disable (onPressed == null) หากเงื่อนไข canSave ไม่ครบ
            onPressed: canSave
                ? () {
                    addPills();
                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                          SnackBar(
                            content: const Text(
                              'บันทึกสำเร็จ!',
                              style:
                                  TextStyle(fontSize: 16, color: Colors.white),
                            ),
                            backgroundColor: Colors.green,
                            duration: const Duration(milliseconds: 400),
                          ),
                        )
                        .closed
                        .then((_) {
                      Navigator.pop(context);
                    });
                  }
                : null,
            child: const Text(
              'บันทึก',
              style: TextStyle(fontSize: 20, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
