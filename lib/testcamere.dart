// import 'dart:io';
// import 'dart:typed_data';
// import 'package:flutter/material.dart';
// import 'package:camera/camera.dart';
// import 'package:tflite_flutter/tflite_flutter.dart';
// import 'package:image/image.dart' as img;

// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   final cameras = await availableCameras();
//   runApp(MyApp(camera: cameras.first));
// }

// class MyApp extends StatelessWidget {
//   final CameraDescription camera;

//   MyApp({required this.camera});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       home: CombinedCameraPage(camera: camera),
//     );
//   }
// }

// class CombinedCameraPage extends StatefulWidget {
//   final CameraDescription camera;

//   CombinedCameraPage({required this.camera});

//   @override
//   State<CombinedCameraPage> createState() => _CombinedCameraPageState();
// }

// class _CombinedCameraPageState extends State<CombinedCameraPage> {
//   late CameraController _controller;
//   late Future<void> _initializeControllerFuture;
//   late Interpreter _interpreter;
//   bool _isCameraInitialized = false;
//   List<DetectionResult> _detectionResults = [];

//   @override
//   void initState() {
//     super.initState();
//     _initializeCamera();
//     loadModel();
//   }

//   Future<void> _initializeCamera() async {
//     _controller = CameraController(widget.camera, ResolutionPreset.medium);
//     _initializeControllerFuture = _controller.initialize();
//     await _initializeControllerFuture;
//     setState(() => _isCameraInitialized = true);
//   }

//   Future<void> loadModel() async {
//     _interpreter = await Interpreter.fromAsset('assets/best-fp16.tflite');
//   }

//   Future<void> capturePhotoAndDetect() async {
//     try {
//       await _initializeControllerFuture;
//       final XFile picture = await _controller.takePicture();

//       // อ่านและประมวลผลภาพที่ถ่ายได้
//       final img.Image image =
//           img.decodeImage(File(picture.path).readAsBytesSync())!;
//       final img.Image resizedImage =
//           img.copyResize(image, width: 640, height: 640);
//       final input = imageToByteListFloat32(resizedImage, 640, 640);

//       // จองพื้นที่สำหรับผลลัพธ์จากโมเดล
//       var output = List.filled(1 * 25200 * 15, 0.0).reshape([1, 25200, 15]);

//       // รันโมเดล
//       _interpreter.run(input, output);

//       // ประมวลผลผลลัพธ์ที่ได้และอัปเดต UI
//       setState(() {
//         _detectionResults = processResults(output);
//       });

//       // แสดงข้อความแจ้งเตือนเมื่อประมวลผลเสร็จ
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('การประมวลผลเสร็จสมบูรณ์!')),
//       );
//     } catch (e) {
//       print('Error: $e');
//     }
//   }

//   Uint8List imageToByteListFloat32(img.Image image, int width, int height) {
//     var convertedBytes = Float32List(width * height * 3);
//     var buffer = Float32List.view(convertedBytes.buffer);
//     int pixelIndex = 0;

//     for (int y = 0; y < height; y++) {
//       for (int x = 0; x < width; x++) {
//         final pixel = image.getPixel(x, y);
//         buffer[pixelIndex++] = (pixel.r / 255.0);
//         buffer[pixelIndex++] = (pixel.g / 255.0);
//         buffer[pixelIndex++] = (pixel.b / 255.0);
//       }
//     }
//     return convertedBytes.buffer.asUint8List();
//   }

//   List<DetectionResult> processResults(List output) {
//     List<DetectionResult> detections = [];

//     for (var detection in output[0]) {
//       double confidence = detection[4];
//       if (confidence > 0.5) {
//         double x = detection[0];
//         double y = detection[1];
//         double width = detection[2];
//         double height = detection[3];
//         int classIndex = detection.sublist(5).indexWhere(
//             (e) => e == detection.sublist(5).reduce((a, b) => a > b ? a : b));

//         detections
//             .add(DetectionResult(x, y, width, height, classIndex, confidence));
//       }
//     }

//     return detections;
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('YOLOv5 Pill Counting'),
//         backgroundColor: Colors.pink,
//       ),
//       body: Column(
//         children: [
//           Expanded(
//             child: Center(
//               child: _isCameraInitialized
//                   ? CameraPreview(_controller)
//                   : const CircularProgressIndicator(),
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(16.0),
//             child: ElevatedButton(
//               onPressed: _isCameraInitialized ? capturePhotoAndDetect : null,
//               style: ElevatedButton.styleFrom(
//                 shape: const CircleBorder(),
//                 padding: const EdgeInsets.all(16),
//               ),
//               child: const Icon(Icons.camera, size: 45),
//             ),
//           ),
//           Expanded(
//             child: ListView.builder(
//               itemCount: _detectionResults.length,
//               itemBuilder: (context, index) {
//                 final detection = _detectionResults[index];
//                 return Card(
//                   margin: const EdgeInsets.all(8.0),
//                   child: ListTile(
//                     title: Text('Class: ${detection.classIndex}'),
//                     subtitle: Text(
//                         'Confidence: ${(detection.confidence * 100).toStringAsFixed(2)}%\nLocation: (${detection.x}, ${detection.y}) Size: (${detection.width}, ${detection.height})'),
//                   ),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class DetectionResult {
//   final double x;
//   final double y;
//   final double width;
//   final double height;
//   final int classIndex;
//   final double confidence;

//   DetectionResult(this.x, this.y, this.width, this.height, this.classIndex,
//       this.confidence);
// }
