import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

int calculateAge(String birthDateString) {
  DateTime birthDate = DateFormat('yyyy-MM-dd', 'en_US').parse(birthDateString);
  DateTime today = DateTime.now();
  int age = today.year - birthDate.year;

  if (today.month < birthDate.month ||
      (today.month == birthDate.month && today.day < birthDate.day)) {
    age--;
  }
  return age;
}

String getGender(String gender, String role) {
  gender = utf8.decode(gender.codeUnits);
  role = utf8.decode(role.codeUnits);
  print("role----------------------------------$role");
  print("gender----------------------------------$gender");
  if (gender == "ชาย" && role == "user") {
    return "assets/images/user_Male.webp";
  } else if (gender == "หญิง" && role == "user") {
    return "assets/images/user_Female.webp";
  } else if (gender == "ชาย" && role == "caregiver") {
    return "assets/images/caregiver_Male.webp";
  } else if (gender == "หญิง" && role == "caregiver") {
    return "assets/images/caregiver_Female.webp";
  } else {
    return "ไม่มีข้อมูล";
  }
}

class FullScreenImagePage extends StatelessWidget {
  final String imagePath;
  final String tag;

  const FullScreenImagePage(
      {required this.imagePath, required this.tag, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () {
          Navigator.pop(context);
        },
        child: Center(
          child: Hero(
            tag: tag,
            child: Image.asset(
              imagePath,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

class FullScreenImageNetwork extends StatelessWidget {
  final String imagePath;
  final String tag;

  const FullScreenImageNetwork(
      {Key? key, required this.imagePath, required this.tag})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () {
          Navigator.pop(context); // ปิด Hero เมื่อกดที่รูป
        },
        child: Center(
          child: Hero(
            tag: tag,
            child: Image.network(
              imagePath,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

String formatTime(String dateTimeString) {
  DateTime dateTime = DateTime.parse(dateTimeString);
  String formattedTime = DateFormat('HH:mm').format(dateTime);
  return formattedTime;
}

Widget buildTextRich(String title, String content) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$title ',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          TextSpan(
            text: content,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black,
            ),
          ),
        ],
      ),
    ),
  );
}
