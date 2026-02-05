import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pill_counting/Home_Page.dart';

class GoogleSigup extends StatelessWidget {
  const GoogleSigup({super.key});

  @override
  Widget build(BuildContext context) {

    
    return MaterialApp(
      debugShowCheckedModeBanner: false, // ปิด Banner Debug
      theme: ThemeData(primarySwatch: Colors.blue), // ตั้งค่าธีม
      home: const GoogleSignInScreen(), // หน้าหลักคือ GoogleSignInScreen
    );
  }
}

class GoogleSignInScreen extends StatefulWidget {
  const GoogleSignInScreen({super.key});

  @override
  State<GoogleSignInScreen> createState() => _GoogleSignInScreenState();
}

class _GoogleSignInScreenState extends State<GoogleSignInScreen> {
    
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
  ValueNotifier userCredential = ValueNotifier('');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Google SignIn Screen')),
      body: ValueListenableBuilder(
        valueListenable: userCredential,
        builder: (context, value, child) {
          return Center(
            child: Column(
              children: [
                Card(
              elevation: 5,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              child: IconButton(
                iconSize: 10,
                icon: Image.network(
                    'http://pngimg.com/uploads/google/google_PNG19635.png',
                    fit: BoxFit.cover),
                onPressed: () async {
                  userCredential.value = await signInWithGoogle();
                  if (userCredential.value != null) {
                    // final user = userCredential.value.user;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => Homepage(
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
            ElevatedButton(onPressed: (){
              signOutFromGoogle();
            }, child: Text("Logout"))
              ],
            )
          );
        },
      ),
    );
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
        final body = {
          'name': user.displayName.toString(),
          'email': user.email.toString(),
          'img': user.photoURL.toString(),
        };

        print("API Body: $body");

        // await callApi(body);
      }

      return userCredential;
    } catch (e) {
      print('exception->$e');
      return null;
    }
  }
}