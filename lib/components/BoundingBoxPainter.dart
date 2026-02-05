import 'package:flutter/material.dart';

class BoundingBoxPainter extends CustomPainter {
  final List<Map<String, dynamic>> detections;
  final double imageWidth, imageHeight;

  // ✅ ใช้ชื่อยาที่คุณกำหนด
  static const List<String> classLabels = [
    "Betalol 10mg",
    "Dafomin 500mg",
    "Enalapril 20mg",
    "Loranta 50mg",
    "Magesto-F",
    "Moxipharm 500mg",
    "Omeprazole",
    "Tiffy",
    "Subcyde-cr",
    "Zytizine",
  ];

  BoundingBoxPainter(this.detections, this.imageWidth, this.imageHeight);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final textStyle = TextStyle(
      color: Colors.white,
      fontSize: 14,
      backgroundColor: Colors.green,
    );

    for (var detection in detections) {
      List bbox = detection["bbox"];
      double xMin = bbox[0] * size.width / imageWidth;
      double yMin = bbox[1] * size.height / imageHeight;
      double xMax = bbox[2] * size.width / imageWidth;
      double yMax = bbox[3] * size.height / imageHeight;
      int classIndex = detection["classIndex"];
      double confidence = detection["confidence"];

      // ✅ วาดกรอบ Bounding Box
      canvas.drawRect(Rect.fromLTRB(xMin, yMin, xMax, yMax), paint);

      // ✅ แสดงชื่อยาและความมั่นใจ
      String className = (classIndex >= 0 && classIndex < classLabels.length)
          ? classLabels[classIndex]
          : "Unknown";

      final textPainter = TextPainter(
        text: TextSpan(
          text: "$className ${(confidence * 100).toStringAsFixed(1)}%",
          style: textStyle,
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(xMin, yMin - 20)); // แสดงชื่อข้างบนกรอบ
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
