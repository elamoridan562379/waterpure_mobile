import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/customer/customer_login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const WaterPureCustomerApp());
}

class WaterPureCustomerApp extends StatelessWidget {
  const WaterPureCustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WaterPure Customer Mobile',
      debugShowCheckedModeBanner: false,
      home: const CustomerLoginScreen(),
    );
  }
}
