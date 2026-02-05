import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pill_counting/SignUp_Page.dart';
import 'package:pill_counting/Token.dart';
import 'package:pill_counting/auth_service.dart';
import 'package:pill_counting/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _authService = AuthService();
  // TextEditingController เพื่อดึงค่าจาก TextField
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // ตัวแปรสำหรับแสดง/ซ่อนรหัสผ่าน
  bool _isPasswordVisible = false;
  void handleLogin() async {
    try {
      // Call login service
      final response = await _authService.login(
          usernameController.text, passwordController.text, '');
      print('response ST-=-=-=-=>: ${response["status"]}');
      if (response["status"] != 200) {
        print("1");
        _showLoginFailedDialog();
        return; // Exit if login fails
      }

      print('username saved: ${response["jsonWt"]}');
      final res = response["res"];
      final token = response["jsonWt"];
      final prefs = await SharedPreferences.getInstance();

      // Save user details in SharedPreferences
      await prefs.setInt('id', res["id"]);
      await prefs.setString('firstname', res["firstname"]);
      await prefs.setString('lastname', res["lastname"]);
      await prefs.setString('gender', res["gender"]);
      await prefs.setString('birth_date', res["birth_date"]);
      await prefs.setString('phone', res["phone"]);
      await prefs.setString('username', res["username"]);
      await prefs.setString('password', res["password"]);
      await prefs.setString('id_account', res["id_account"]);
      await prefs.setString('email', res["email"]);

      final role = res["role"];
      await prefs.setInt('id_role', role["id"]);
      await prefs.setString('role_name', role["role"]);

      if (role["id"] == 2 && res["id_care"] != null) {
        await prefs.setInt('id_care', res["id_care"]);
      }

      await saveToken(token);

      if (role["role"] == "caregiver" || role["role"] == "user") {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Homepage(),
          ),
        );
      } else {
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      print("Login failed: $e");
      _showLoginFailedDialog();
    }
  }

  void _showLoginFailedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          "การเข้าสู่ระบบล้มเหลว",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: const Text(
          "ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง",
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Clear ข้อมูลใน TextField
              usernameController.clear();
              passwordController.clear();
            },
            child: const Text(
              "ตกลง",
              style: TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> signOutFromGoogle() async {
    try {
      await GoogleSignIn().disconnect();
      await GoogleSignIn().signOut();
      await FirebaseAuth.instance.signOut();
      return true;
    } catch (e) {
      print('Logout exception: $e');
      return false;
    }
  }

  Future<dynamic> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

      final GoogleSignInAuthentication? googleAuth =
          await googleUser?.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth?.accessToken,
        idToken: googleAuth?.idToken,
      );

      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      final user = userCredential.user;

      if (user != null) {
        final Map<String, dynamic> body = {
          'email': user.email.toString(),
        };

        final response = await http.post(
          Uri.parse("${dotenv.env['path']}/api/account"),
          body: jsonEncode(body),
          headers: {
            "Content-Type": "application/json",
            "Accept": "application/json",
          },
        );
        final decodedResponse = jsonDecode(utf8.decode(response.bodyBytes));

        if (decodedResponse["msg"] == 'Account already exist') {
          final response =
              await _authService.login('', '', user.email.toString());
          print('response ST-=-=-=-=>: ${response["status"]}');
          if (response["status"] != 200) {
            print("1");
            _showLoginFailedDialog();
            return; // Exit if login fails
          }

          print('username saved: ${response["jsonWt"]}');

          final res = response["res"];
          final token = response["jsonWt"];
          final prefs = await SharedPreferences.getInstance();
          print(
              'res ______________________________________________________________${res}');

          // Save user details in SharedPreferences
          await prefs.setInt('id', res["id"]);
          await prefs.setString('firstname', res["firstname"]);
          await prefs.setString('lastname', res["lastname"]);
          await prefs.setString('gender', res["gender"]);
          await prefs.setString('birth_date', res["birth_date"]);
          await prefs.setString('phone', res["phone"]);
          await prefs.setString('username', res["username"]);
          await prefs.setString('password', res["password"]);
          await prefs.setString('id_account', res["id_account"]);
          await prefs.setString('email', res["email"]);

          final role = res["role"];
          await prefs.setInt('id_role', role["id"]);
          await prefs.setString('role_name', role["role"]);

          if (role["role"] == "user" && res["id_care"] != null) {
            await prefs.setInt('id_care', res["id_care"]);
          }
          print(
              '______________________________________________________________step saved token______________________________________________________________');

          await saveToken(token);

          if (role["role"] == "caregiver" || role["role"] == "user") {
            print(
                '______________________________________________________________step pusg navi______________________________________________________________');

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => Homepage(),
              ),
            );
          } else {
            print(
                '______________________________________________________________step error push______________________________________________________________');

            Navigator.pushReplacementNamed(context, '/login');
          }
        } else {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (context) => SignUpPage(
                    firstname: user.displayName.toString(),
                    email: user.email.toString(),
                  )));
        }
        // await callApi(body);
      }

      return userCredential;
    } catch (e) {
      print('exception->$e');
      return null;
    }
  }

  ValueNotifier userCredential = ValueNotifier('');
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.pink,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/background.webp'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              // ignore: deprecated_member_use
              Colors.white.withOpacity(0.3), // ปรับความจาง (0.0-1.0)
              BlendMode.dstATop,
            ), // ให้รูปเต็มพื้นที่
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 80,
                  backgroundColor: Colors.grey,
                  backgroundImage:
                      AssetImage('assets/images/logo.png'), // ใส่รูปโลโก้
                ),
                const SizedBox(height: 20),
                const Text(
                  "Pill Counting",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: usernameController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.person),
                    hintText: "ชื่อผู้ใช้",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passwordController,
                  obscureText: !_isPasswordVisible,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.lock),
                    hintText: "รหัสผ่าน",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _isPasswordVisible = !_isPasswordVisible;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    handleLogin();
                    // signOutFromGoogle();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[400],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 75, vertical: 15),
                  ),
                  child: const Text(
                    "เข้าสู่ระบบ",
                    style: TextStyle(
                        fontSize: 20,
                        color: Colors.black,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () async {
                    await signInWithGoogle();
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 30, vertical: 10),
                  ),
                  label: const Text(
                    "ดำเนินการต่อด้วย Google",
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                  icon: const Icon(
                    Icons.login,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () {
                    // Navigate to the Sign-Up Page
                    Navigator.of(context).push(
                        MaterialPageRoute(builder: (context) => SignUpPage()));
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    "ยังไม่มีบัญชี? สมัครสมาชิก",
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
