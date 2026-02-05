import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:pill_counting/components/BoundingBoxPainter.dart';
import 'package:pill_counting/components/Service_Camera.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:path/path.dart' as path;

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPage();
}

class _CameraPage extends State<CameraPage> {
  final CameraService _cameraService = CameraService();
  bool _isCameraInitialized = false;
  String? _capturedImagePath;
  Interpreter? _interpreter;
  String? _processedImagePath;
  String? userId;
  String pillNameToSave = '';
  // ตัวแปรสำหรับแสดงสถานะ "กำลังประมวลผล"
  bool isProcessing = false;
  // ตัวแปรสำหรับเปิด/ปิด overlay (Bounding Box, Class Label, Confidence Score)
  bool _showOverlay = true;

  List<Map<String, dynamic>> detections = []; // เก็บข้อมูลจากโมเดล

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _loadModel();
  }

  Future<Map<String, dynamic>> uploadPillCheck({
    required String userId,
    required File file,
    required String pillName,
    required int status,
  }) async {
    try {
      var request = http.MultipartRequest(
          "POST", Uri.parse("${dotenv.env['path']}/api/upload"));

      // เพิ่มข้อมูลในฟอร์ม
      request.fields["userid"] = userId;
      request.fields["pillName"] = pillName;
      request.fields["status"] = status.toString();

      // เพิ่มไฟล์ไปใน FormData
      var fileStream = http.ByteStream(file.openRead());
      var length = await file.length();
      var multipartFile = http.MultipartFile(
        "file",
        fileStream,
        length,
        filename: path.basename(file.path),
      );

      request.files.add(multipartFile);

      var response = await request.send();

      if (response.statusCode == 200) {
        var responseBody = await response.stream.bytesToString();
        return jsonDecode(responseBody);
      } else {
        return {"msg": "Upload failed", "status": response.statusCode};
      }
    } catch (e) {
      return {"msg": "Error: $e", "status": 500};
    }
  }

  // โหลดโมเดล TFLite
  Future<void> _loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/ModelPills10.tflite');
      print("✅ โหลดโมเดลสำเร็จ");
    } catch (e) {
      print("❌ โหลดโมเดลไม่สำเร็จ: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("เกิดข้อผิดพลาดในการโหลดโมเดล!")),
      );
    }
  }

  // เริ่มต้นกล้อง
  Future<void> _initializeCamera() async {
    try {
      await _cameraService.initializeCamera();
      final pref = await SharedPreferences.getInstance();
      setState(() {
        _isCameraInitialized = true;
        userId = pref.getInt('id').toString();
      });
    } catch (e) {
      print("Error initializing camera: $e");
    }
  }

  @override
  void dispose() {
    _cameraService.dispose();
    _interpreter?.close();
    super.dispose();
  }

  // ฟังก์ชันถ่ายภาพแล้วรันโมเดล
  Future<void> _capturePhoto() async {
    try {
      // รีเซ็ตข้อมูลเก่า
      setState(() {
        _capturedImagePath = null;
        _processedImagePath = null;
        detections = [];
      });

      // ถ่ายภาพใหม่
      final imagePath = await _cameraService.capturePhoto();
      print('imagePath ---> $imagePath');
      setState(() {
        _capturedImagePath = imagePath;
      });

      // รันโมเดลบนภาพที่ถ่าย
      await _runModelOnImage(imagePath);
    } catch (e) {
      print("❌ Error capturing photo: $e");
    }
  }

  // ฟังก์ชัน preprocess ภาพและรัน inference
  Future<void> _runModelOnImage(String imagePath) async {
    // ตั้งค่าสถานะเป็นกำลังประมวลผล
    setState(() {
      _processedImagePath = null;
      isProcessing = true;
    });

    if (_interpreter == null) return;
    print('imagePath2 ---> $imagePath');
    final bytes = await File(imagePath).readAsBytes();
    img.Image? image = img.decodeImage(bytes);
    if (image == null) {
      print("ไม่สามารถ decode รูปภาพได้");
      setState(() {
        isProcessing = false;
      });
      return;
    }

    // ลดขนาดภาพสำหรับแสดงผล (เช่น 320x320)
    img.Image resizedImageDisplay =
        img.copyResize(image, width: 320, height: 320);
    // บันทึกภาพที่ลดขนาดแล้วลงในไฟล์ใหม่
    String processedImagePath =
        "${Directory.systemTemp.path}/${DateTime.now()}-processed_image.jpg";
    File(processedImagePath)
        .writeAsBytesSync(img.encodeJpg(resizedImageDisplay));

    // ปรับขนาดภาพให้ตรงกับ input ของโมเดล (640x640)
    img.Image resizedImageModel =
        img.copyResize(image, width: 640, height: 640);

    // สร้าง input tensor: [1, 640, 640, 3]
    var input = List.generate(1, (i) {
      return List.generate(640, (j) {
        return List.generate(640, (k) {
          img.Pixel pixel = resizedImageModel.getPixel(k, j);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        });
      });
    });

    // เตรียม output tensor สำหรับ Object Detection
    var output = List.generate(1, (i) {
      return List.generate(25200, (j) => List.filled(15, 0.0));
    });

    // รันโมเดล
    _interpreter?.run(input, output);

    List<Map<String, dynamic>> newDetections = [];
    for (var result in output[0]) {
      double xCenter = result[0] * 640;
      double yCenter = result[1] * 640;
      double width = result[2] * 640;
      double height = result[3] * 640;
      double confidence = result[4];

      double xMin = xCenter - (width / 2);
      double yMin = yCenter - (height / 2);
      double xMax = xCenter + (width / 2);
      double yMax = yCenter + (height / 2);

      List<double> classProbabilities = result.sublist(5, 15);
      int classIndex = classProbabilities.indexWhere(
          (e) => e == classProbabilities.reduce((a, b) => a > b ? a : b));

      if (confidence > 0.5) {
        newDetections.add({
          "bbox": [
            xMin / 2,
            yMin / 2,
            xMax / 2,
            yMax / 2
          ], // ลดขนาด bbox ลงครึ่งหนึ่งให้เข้ากับภาพแสดงผล
          "confidence": confidence,
          "classIndex": classIndex,
        });
      }
    }

    setState(() {
      detections = nonMaximumSuppression(newDetections, 0.5);
      _processedImagePath = processedImagePath;
      isProcessing = false; // สิ้นสุดการประมวลผล
    });
    print("Objects Detected: $detections");
  }

  void _saveResults(Map<String, int> pillCount) {
    print("บันทึกผลลัพธ์: $pillCount");

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("บันทึกข้อมูลสำเร็จ")),
    );

    // ปิดผลลัพธ์หลังบันทึก
    setState(() {
      _capturedImagePath = null;
      _processedImagePath = null;
      detections = [];
    });
  }

  List<Map<String, dynamic>> nonMaximumSuppression(
      List<Map<String, dynamic>> boxes, double iouThreshold) {
    if (boxes.isEmpty) return [];

    // เรียงลำดับ Bounding Box ตามความมั่นใจ (จากมากไปน้อย)
    boxes.sort((a, b) => b['confidence'].compareTo(a['confidence']));

    List<Map<String, dynamic>> result = [];

    while (boxes.isNotEmpty) {
      var bestBox = boxes.removeAt(0);
      result.add(bestBox);

      // กรองออก Bounding Box ที่มีค่า IoU สูงกว่า threshold
      boxes.removeWhere(
          (box) => calculateIoU(bestBox['bbox'], box['bbox']) > iouThreshold);
    }

    return result;
  }

  // ฟังก์ชันคำนวณ IoU (Intersection over Union)
  double calculateIoU(List<double> boxA, List<double> boxB) {
    double xA = max(boxA[0], boxB[0]);
    double yA = max(boxA[1], boxB[1]);
    double xB = min(boxA[2], boxB[2]);
    double yB = min(boxA[3], boxB[3]);

    double interArea = max(0, xB - xA) * max(0, yB - yA);
    double boxAArea = (boxA[2] - boxA[0]) * (boxA[3] - boxA[1]);
    double boxBArea = (boxB[2] - boxB[0]) * (boxB[3] - boxB[1]);

    return interArea / (boxAArea + boxBArea - interArea);
  }

// ฟังก์ชันดึงข้อมูล id_shape ตามชื่อยา
  Future<Map<String, String>> fetchPillShape(List<String> pillNames) async {
    Map<String, String> pillShapes = {};

    try {
      final response =
          await http.get(Uri.parse("${dotenv.env['path']}/api/pills"));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final pills = data['res'] as List;

        for (var pill in pills) {
          String name = pill['pills_name'];
          if (pillNames.contains(name)) {
            pillShapes[name] = pill['id_shape'].toString();
          }
        }
      }
    } catch (e) {
      print("❌ Error fetching pill shapes: $e");
    }

    return pillShapes;
  }

  Future<Map<String, String>> fetchTypeShape(List<String> idShapes) async {
    Map<String, String> typeShapes = {};

    try {
      final response =
          await http.get(Uri.parse("${dotenv.env['path']}/api/type_shape"));

      if (response.statusCode == 200) {
        final data = json
            .decode(utf8.decode(response.bodyBytes)); // แปลงให้อ่านภาษาไทยได้
        final types = data['res'] as List;

        for (var type in types) {
          String id = type['id'].toString();
          if (idShapes.contains(id)) {
            typeShapes[id] = type['types_shape'];
          }
        }
      }
    } catch (e) {
      print("❌ Error fetching type shapes: $e");
    }

    return typeShapes;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        SystemNavigator.pop(); // ออกจากแอป Android
        return false; // ไม่ให้กลับไปหน้าก่อนหน้า
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            "ถ่ายภาพนับเม็ดยา",
            style: TextStyle(fontSize: 24, color: Colors.white),
          ),
          backgroundColor: Colors.pink,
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
            // แสดงกล้องและปุ่มถ่ายภาพ
            Column(
              children: [
                Expanded(
                  child: Center(
                    child: _isCameraInitialized
                        ? _capturedImagePath == null
                            ? _buildCameraPreview() // แสดง preview ของกล้อง
                            : Container() // ซ่อน preview เมื่อถ่ายภาพแล้ว
                        : const CircularProgressIndicator(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    onPressed: _isCameraInitialized ? _capturePhoto : null,
                    style: ElevatedButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(16),
                    ),
                    child: const Icon(Icons.camera_alt, size: 45),
                  ),
                )
              ],
            ),
            // Overlay Card แสดงภาพที่ถ่ายและผลลัพธ์จากโมเดล
            if (_capturedImagePath != null)
              Positioned.fill(
                child: Container(
                  color: Colors.black54,
                  child: Center(
                    child: _buildResultCard(),
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }

  // แสดง preview ของกล้อง
  Widget _buildCameraPreview() {
    return _cameraService.getPreview();
  }

  Widget _buildResultCard() {
    if (isProcessing) {
      return Card(
        elevation: 4,
        margin: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text(
                "กำลังประมวลผล",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    }

    Map<String, int> pillCount = {};
    for (var detection in detections) {
      int classIndex = detection["classIndex"];
      if (classIndex >= 0 &&
          classIndex < BoundingBoxPainter.classLabels.length) {
        String pillName = BoundingBoxPainter.classLabels[classIndex];
        pillCount[pillName] = (pillCount[pillName] ?? 0) + 1;
      }
    }

    return FutureBuilder<Map<String, String>>(
      future: fetchPillShape(pillCount.keys.toList()), // ดึง id_shape
      builder: (context, pillShapeSnapshot) {
        if (pillShapeSnapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        Map<String, String> pillShapes = pillShapeSnapshot.data ?? {};
        List<String> idShapes = pillShapes.values.toList();

        return FutureBuilder<Map<String, String>>(
          future: fetchTypeShape(idShapes), // ดึง type_shape
          builder: (context, typeShapeSnapshot) {
            if (typeShapeSnapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }

            Map<String, String> typeShapes = typeShapeSnapshot.data ?? {};

            // 📌 นับจำนวนยาแต่ละรูปทรง
            Map<String, int> shapeCount = {};
            pillCount.forEach((pillName, count) {
              String idShape = pillShapes[pillName] ?? "ไม่พบข้อมูล";
              String typeShape = typeShapes[idShape] ?? "ไม่พบข้อมูล";
              shapeCount[typeShape] = (shapeCount[typeShape] ?? 0) + count;
            });

            return Card(
              elevation: 4,
              margin: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("แสดงข้อมูล: "),
                          Switch(
                            value: _showOverlay,
                            onChanged: (value) {
                              setState(() {
                                _showOverlay = value;
                              });
                            },
                            activeColor: Colors.green, // สีเมื่อเปิด
                            inactiveThumbColor: Colors.red, // สีของปุ่มเมื่อปิด
                            inactiveTrackColor:
                                Colors.black26, // สีพื้นหลังเมื่อปิด
                          )
                        ],
                      ),
                    ),
                    if (_processedImagePath != null)
                      Stack(
                        children: [
                          Image.file(File(_processedImagePath!),
                              fit: BoxFit.cover),
                          if (_showOverlay)
                            Positioned.fill(
                              child: CustomPaint(
                                painter: BoundingBoxPainter(
                                  detections,
                                  320,
                                  320,
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    if (pillCount.isNotEmpty)
                      Column(
                        children: [
                          const Text(
                            "📌 รายการยา:",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),

                          // ✅ แสดงรายการยา (ชื่อซ้าย - จำนวนขวา)
                          if (pillCount.isNotEmpty)
                            Column(
                              children: pillCount.entries.map((entry) {
                                String pillName = entry.key;
                                pillNameToSave = pillName;
                                int count = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0, vertical: 4.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment
                                        .spaceBetween, // ชื่อซ้าย - จำนวนขวา
                                    children: [
                                      Text(
                                        pillName, // แสดงชื่อยา
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        "จำนวน $count เม็ด", // แสดงจำนวนเม็ด
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            )
                          else
                            const Text(
                              "ไม่พบยาในภาพ",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),

                          const SizedBox(height: 16),

                          const Text(
                            "📌 สรุปจำนวนยาตามรูปทรง:",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),

                          if (shapeCount.isNotEmpty)
                            Column(
                              children: shapeCount.entries.map((entry) {
                                String shape = entry.key;
                                int count = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0, vertical: 4.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment
                                        .spaceBetween, // จัดให้ชื่อซ้าย - จำนวนขวา
                                    children: [
                                      Text(
                                        shape, // แสดงรูปทรงยา
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        "จำนวน $count เม็ด", // แสดงจำนวนเม็ดตามรูปทรง
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            )
                          else
                            const Text(
                              "ไม่พบข้อมูลรูปทรง",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                        ],
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text(
                          "ไม่พบยาในภาพ",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _capturedImagePath = null;
                              _processedImagePath = null;
                              detections = [];
                            });
                          },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue),
                          child: const Text(
                            "ถ่ายใหม่",
                            style: TextStyle(fontSize: 18, color: Colors.white),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: pillCount.isEmpty
                              ? null
                              : () {
                                  uploadPillCheck(
                                    userId: userId ?? '',
                                    file: File(_capturedImagePath!),
                                    pillName: pillNameToSave,
                                    status: 0,
                                  );
                                  _saveResults(pillCount);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: pillCount.isEmpty
                                ? Colors.grey
                                : Colors.green, // เปลี่ยนสีปุ่มถ้า disable
                          ),
                          child: const Text(
                            "บันทึก",
                            style: TextStyle(fontSize: 18, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
