import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CameraService {
  CameraController? _controller;
  late List<CameraDescription> _cameras;

  /// เริ่มต้นและเลือกกล้อง
  Future<void> initializeCamera() async {
    _cameras = await availableCameras();
    if (_cameras.isNotEmpty) {
      _controller = CameraController(
        _cameras.first,
        ResolutionPreset.high,
        enableAudio: false, // ปิดเสียงหากไม่ต้องการใช้ไมโครโฟน
      );
      await _controller?.initialize();

      // 🔹 กำหนดให้แอปทำงานในแนวตั้งเท่านั้น
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } else {
      throw Exception("ไม่พบกล้องในอุปกรณ์");
    }
  }

  /// แสดงตัวอย่างกล้อง
  Widget getPreview() {
    if (_controller != null && _controller!.value.isInitialized) {
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.rotationZ(90 * (3.14 / 180)), // หมุนกลับ
        child: AspectRatio(
          aspectRatio: 1.0, // 🔹 ปรับอัตราส่วนแนวตั้งให้เหมาะสม
          child: CameraPreview(_controller!),
        ),
      );
    } else {
      return const Center(child: CircularProgressIndicator());
    }
  }

  /// ถ่ายภาพ
  Future<String> capturePhoto() async {
    if (_controller != null && _controller!.value.isInitialized) {
      final XFile image = await _controller!.takePicture();
      return image.path;
    } else {
      throw Exception("กล้องยังไม่ได้เริ่มต้น");
    }
  }

  /// ปิดการทำงานของกล้อง
  void dispose() {
    _controller?.dispose();
  }
}
