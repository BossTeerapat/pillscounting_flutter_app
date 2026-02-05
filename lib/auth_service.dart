import 'dart:convert';
// ignore: depend_on_referenced_packages
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AuthService {
  Future<Map<String, dynamic>> login(String username, String password, String email) async {
    final response = await http.post(
      Uri.parse(
          "${dotenv.env['path']}/api/account/auth"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "username": username,
        "password": password,
        "email": email,
      }),
    );

    if (response.statusCode == 200) {
      final decodedResponse = jsonDecode(response.body);
    

      if (decodedResponse['res'] == null) {
        throw Exception("Login failed: 'res' is null in the response");
      }
      return decodedResponse; // คืนค่าที่ Decode แล้ว
    } else {
      throw Exception("Login failed: ${response.body}");
    }
  }

  Future<bool> validateToken(String token) async {
    final response = await http.get(
      Uri.parse(
          "${dotenv.env['path']}/api/account/auth"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token"
      },
    );

    return response.statusCode == 200;
  }
}