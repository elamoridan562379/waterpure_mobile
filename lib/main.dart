import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'screens/customer/customer_login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const WaterPureApp());
}

class WaterPureApp extends StatelessWidget {
  const WaterPureApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WaterPure Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter',
        useMaterial3: true,
      ),
      home: const CustomerLoginScreen(),
    );
  }
}
