import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final storage = FlutterSecureStorage();

//เก็บ Token
Future<void> saveToken(String token) async{
  await storage.write(key: "auth_token", value: token);
}

//ดึง Token
Future<String?> getToken() async{
  return await storage.read(key: "auth_token");
}

//ลบ Token
Future<void> removeToken() async{
  await storage.delete(key: "auth_token");
}