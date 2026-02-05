import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:pill_counting/Login_Page.dart';
import 'package:pill_counting/Token.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pill_counting/auth_service.dart';

class SignUpPage extends StatefulWidget {
  final String? email;
  final String? firstname;
  final int? id;
  const SignUpPage({super.key, this.email, this.firstname, this.id});

  @override
  _SignUpPageState createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController idAccountController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final _authService = AuthService();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isPasswordMatched = false;
  String? _selectedGender;
  String? _selectedRole;
  String? _selectedDate;

  final List<String> genderOptions = ['ชาย', 'หญิง'];
  List<Map<String, dynamic>> roleOptions = [];

  void _checkPasswordMatch() {
    setState(() {
      _isPasswordMatched =
          confirmPasswordController.text == passwordController.text &&
              confirmPasswordController.text.isNotEmpty;
    });
  }

  Future<void> postdata() async {
    try {
      final Map<String, dynamic> body = {
        'firstname': firstNameController.text,
        'lastname': lastNameController.text,
        'gender': _selectedGender,
        'birth_date': _selectedDate,
        'phone': phoneController.text,
        'email': emailController.text,
        'username': usernameController.text,
        'password': passwordController.text,
        'id_role': _selectedRole,
        'id_account': idAccountController.text
      };

      final response = await http.post(
        Uri.parse("${dotenv.env['path']}/api/account"),
        body: jsonEncode(body),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
      );
      final decodedResponse =
          jsonDecode(utf8.decode(response.bodyBytes)); // แปลงข้อมูล UTF-8

      if (widget.email != null) {
        final response = await _authService.login('', '', widget.email!);
        print('response ST-=-=-=-=>: ${response["status"]}');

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
      }
      if (decodedResponse["status"] != 200) {
        return;
      }
    } catch (e) {}
  }

  Future<void> getrole() async {
    try {
      final response =
          await http.get(Uri.parse("${dotenv.env['path']}/api/role"));

      final decodedResponse =
          jsonDecode(utf8.decode(response.bodyBytes)); // แปลงข้อมูล UTF-8
      if (decodedResponse["status"] != 200) {
        print("Error: API returned error status");
        return;
      }
      if (decodedResponse["res"] != null && decodedResponse["res"] is List) {
        setState(() {
          if (widget.firstname != null && widget.email != null) {
            firstNameController.text = widget.firstname!;
            emailController.text = widget.email!;
          }
          roleOptions.addAll((decodedResponse["res"] as List)
              .map((item) => Map<String, dynamic>.from(item))
              .toList());
        });
      }
    } catch (e) {
      print(e);
    }
  }

  @override
  void initState() {
    super.initState();
    getrole();
    confirmPasswordController.addListener(_checkPasswordMatch);
  }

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
                const SizedBox(height: 30),
                CircleAvatar(
                  radius: 60,
                  backgroundImage:
                      AssetImage('assets/images/logo.png'), // ใส่รูปโลโก้
                ),
                const SizedBox(height: 20),
                const Text(
                  "สร้างบัญชีผู้ใช้",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: firstNameController,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[a-zA-Zก-ฮะ-์เ-ๅ]'), // ครอบคลุมสระและพยัญชนะไทย
                    ),
                  ],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.person),
                    hintText: "ชื่อ",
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
                  controller: lastNameController,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[a-zA-Zก-ฮะ-์เ-ๅ]'), // ครอบคลุมสระและพยัญชนะไทย
                    ),
                  ],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.person_outline),
                    hintText: "นามสกุล",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedGender,
                  onChanged: (value) {
                    setState(() {
                      _selectedGender = value;
                    });
                  },
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.wc),
                    hintText: "เพศ",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  dropdownColor: Colors.white,
                  style: const TextStyle(color: Colors.black, fontSize: 16),
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.black),
                  items: genderOptions.map((gender) {
                    return DropdownMenuItem(
                      value: gender,
                      child: Text(gender, style: const TextStyle(fontSize: 16)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () async {
                    DateTime? pickedDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(1850),
                      lastDate: DateTime.now(),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        _selectedDate = pickedDate.toIso8601String();
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.calendar_today,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _selectedDate != null
                              ? "${DateTime.parse(_selectedDate!).day}/${DateTime.parse(_selectedDate!).month}/${DateTime.parse(_selectedDate!).year}"
                              : "วัน/เดือน/ปีเกิด",
                          style: TextStyle(
                            fontSize: 16,
                            color: _selectedDate != null
                                ? Colors.black
                                : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  onChanged: (value) {
                    setState(() {
                      _selectedRole = value;
                    });
                  },
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.assignment_ind),
                    hintText: "บทบาท",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  dropdownColor: Colors.white,
                  style: const TextStyle(color: Colors.black, fontSize: 16),
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.black),
                  items: roleOptions
                      .where((role) =>
                          role['role'] == 'caregiver' ||
                          role['role'] ==
                              'user') // ✅ กรองเฉพาะ caregiver และ user
                      .map((role) {
                    return DropdownMenuItem<String>(
                      value: role['id'].toString(), // ✅ เก็บค่า id
                      child: Text(
                        role['role'] == "caregiver"
                            ? "${role['role']} (ผู้ดูแล)"
                            : "${role['role']} (ผู้ใช้งาน)", // ✅ แก้ไข "user" เป็น "ผู้ใช้งาน"
                        style: const TextStyle(fontSize: 16),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly, // รับเฉพาะตัวเลข
                    LengthLimitingTextInputFormatter(
                        10), // input ไม่เกิน 10 ตัว
                  ],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.phone),
                    hintText: "โทรศัพท์",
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
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.email),
                    hintText: "Email",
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
                  controller: usernameController,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'[a-zA-Zก-ฮ0-9]')), // เพิ่มให้รองรับตัวเลข
                  ],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.person),
                    hintText: "Username",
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
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(
                        RegExp(r'\s')), // ป้องกันการใส่ช่องว่าง
                  ],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.lock),
                    hintText: "Password",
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
                const SizedBox(height: 10),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: !_isConfirmPasswordVisible,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(
                        RegExp(r'\s')), // ป้องกันการใส่ช่องว่าง
                  ],
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.lock_outline),
                    hintText: "Confirm Password",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isPasswordMatched)
                          const Icon(Icons.check_circle, color: Colors.green),
                        IconButton(
                          icon: Icon(
                            _isConfirmPasswordVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _isConfirmPasswordVisible =
                                  !_isConfirmPasswordVisible;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: idAccountController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.tag),
                    hintText: "Account ID",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    String firstName = firstNameController.text;
                    String lastName = lastNameController.text;
                    String? gender = _selectedGender;
                    String? role = _selectedRole;
                    String username = usernameController.text;
                    String password = passwordController.text;
                    String confirmPassword = confirmPasswordController.text;
                    String phone = phoneController.text;
                    String idAccount = idAccountController.text;

                    if (firstName.isEmpty ||
                        lastName.isEmpty ||
                        gender == null ||
                        _selectedDate == null ||
                        role == null ||
                        username.isEmpty ||
                        password.isEmpty ||
                        confirmPassword.isEmpty ||
                        phone.isEmpty ||
                        phone.length != 10 ||
                        idAccount.isEmpty ||
                        emailController.text.isEmpty ||
                        !RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                            .hasMatch(emailController.text) ||
                        !emailController.text.endsWith(".com")) {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text(
                            "การสมัครล้มเหลว",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          content: const Text(
                              "-กรุณากรอกข้อมูลให้ครบถ้วน\n-กรอกรูปแบบอีเมลต้องให้ถูกต้อง\n-กรอกเบอร์มือถือให้ครบ 10 หลัก",
                              style: TextStyle(fontSize: 16)),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: const Text("ตกลง"),
                            ),
                          ],
                        ),
                      );
                    } else if (password != confirmPassword) {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text(
                            "การสมัครล้มเหลว",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          content: const Text("รหัสผ่านไม่ตรงกัน",
                              style: TextStyle(fontSize: 16)),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: const Text("ตกลง"),
                            ),
                          ],
                        ),
                      );
                    } else {
                      postdata(); //เอาฟังก์ชั่น api มาใส่ในปุ่มเพื่อยิงไปที่ db
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text("สมัครสำเร็จ"),
                          content:
                              Text("บัญชีผู้ใช้ของคุณถูกสร้างเรียบร้อยแล้ว"),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context); // ปิด Dialog ก่อน
                                if (widget.email != null) {
                                  Navigator.pushReplacementNamed(context, '/');
                                } else {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            LoginPage()), // กดปิดแล้วกลับไปหน้า LoginPage
                                  );
                                }
                              },
                              child: const Text("ตกลง"),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 70, vertical: 15),
                  ),
                  child: const Text(
                    "สมัครสมาชิก",
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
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
