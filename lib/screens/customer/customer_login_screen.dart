import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'customer_dashboard.dart';

class CustomerLoginScreen extends StatefulWidget {
  const CustomerLoginScreen({super.key});

  @override
  State<CustomerLoginScreen> createState() => _CustomerLoginScreenState();
}

class _CustomerLoginScreenState extends State<CustomerLoginScreen> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool hidePassword = true;
  bool rememberMe = true;
  bool isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> loginCustomer() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage('Please enter your email and password.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password
      );

      final user = credential.user;

      if (user == null) {
        showMessage('Login failed. User account not found.');
        setState(() => isLoading = false);
        return;
      }

      // Check if email is verified
      if (!user.emailVerified) {
        await FirebaseAuth.instance.signOut();

        final shouldResend = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Email Not Verified'),
            content: Text(
              'Please verify your email address first.\n\n'
                  'A verification link was sent to:\n$email\n\n'
                  'Click "Resend" if you need a new link.',
              style: GoogleFonts.inter(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                ),
                child: const Text('Resend'),
              ),
            ],
          ),
        );

        if (shouldResend == true) {
          await user.sendEmailVerification();
          showMessage('Verification email sent! Please check your inbox.');
        }

        setState(() => isLoading = false);
        return;
      }

      // Check if user exists in Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!userDoc.exists) {
        // Create customer profile if it doesn't exist
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': user.displayName ?? 'Customer',
          'email': user.email ?? '',
          'phone': '',
          'address': '',
          'role': 'customer',
          'status': 'active',
          'emailVerified': user.emailVerified,
          'totalGallons': 0,
          'creditBalance': 0,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final userData = userDoc.data() as Map<String, dynamic>;
        final role = userData['role']?.toString().toLowerCase() ?? '';

        if (role != 'customer') {
          await FirebaseAuth.instance.signOut();
          showMessage('This account is not registered as a customer.');
          setState(() => isLoading = false);
          return;
        }

        final status = userData['status']?.toString().toLowerCase() ?? 'active';
        if (status != 'active') {
          await FirebaseAuth.instance.signOut();
          showMessage('Your account is not active. Please contact support.');
          setState(() => isLoading = false);
          return;
        }
      }

      final prefs = await SharedPreferences.getInstance();
      if (rememberMe) {
        await prefs.setBool('customer_logged_in', true);
        await prefs.setString('customer_email', email);
        await prefs.setString('customer_uid', user.uid);
      } else {
        await prefs.remove('customer_logged_in');
        await prefs.remove('customer_email');
        await prefs.remove('customer_uid');
      }

      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const CustomerDashboard())
      );

    } on FirebaseAuthException catch (e) {
      String message = 'Login failed. Please try again.';
      if (e.code == 'user-not-found') message = 'No account found with this email.';
      if (e.code == 'wrong-password') message = 'Incorrect password.';
      if (e.code == 'invalid-email') message = 'Invalid email address.';
      if (e.code == 'invalid-credential') message = 'Invalid email or password.';
      if (e.code == 'network-request-failed') message = 'No internet connection.';
      showMessage(message);
    } catch (e) {
      showMessage('Something went wrong. Please try again.');
    }

    if (mounted) setState(() => isLoading = false);
  }

  Future<void> forgotPassword() async {
    final email = emailController.text.trim();
    if (email.isEmpty) {
      showMessage('Please enter your email first.');
      return;
    }

    setState(() => isLoading = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Password Reset Email Sent'),
          content: Text(
            'A password reset link has been sent to:\n$email\n\n'
                'Please check your inbox and follow the instructions.',
            style: GoogleFonts.inter(),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
              ),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Unable to send reset email.';
      if (e.code == 'user-not-found') message = 'No account found with this email.';
      if (e.code == 'invalid-email') message = 'Invalid email address.';
      showMessage(message);
    }

    setState(() => isLoading = false);
  }

  Future<void> createAccount() async {
    final result = await showDialog<_RegisterResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _CustomerRegisterDialog(),
    );

    if (result == null) return;

    emailController.text = result.email;
    passwordController.text = result.password;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verification Email Sent'),
        content: Text(
          'Please check your email inbox at:\n${result.email}\n\n'
              'Click the verification link in the email before logging in.\n\n'
              'Check your spam folder if you don\'t see it.',
          style: GoogleFonts.inter(),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _logoHeader(),
                  const SizedBox(height: 38),
                  Text('Welcome Back', style: GoogleFonts.manrope(fontSize: 32, fontWeight: FontWeight.w900, color: textDark)),
                  const SizedBox(height: 8),
                  Text('Login to place orders, confirm payment, and track your delivery.', style: GoogleFonts.inter(fontSize: 15, height: 1.5, color: textMuted)),
                  const SizedBox(height: 30),
                  _loginCard(),
                  const SizedBox(height: 22),
                  _createAccountSection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _logoHeader() {
    return Row(
      children: [
        Container(
          height: 54,
          width: 54,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [primaryBlue, cyanBlue], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: primaryBlue.withOpacity(0.20), blurRadius: 16, offset: const Offset(0, 7))],
          ),
          child: const Icon(Icons.water_drop_outlined, color: Colors.white, size: 30),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('WaterPure', style: GoogleFonts.manrope(fontSize: 27, fontWeight: FontWeight.w900, color: primaryBlue)),
            Text('CUSTOMER MOBILE', style: GoogleFonts.inter(fontSize: 10, letterSpacing: 1.8, color: textMuted, fontWeight: FontWeight.w800)),
          ],
        ),
      ],
    );
  }

  Widget _loginCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFEAF0F8)),
        boxShadow: [BoxShadow(color: primaryBlue.withOpacity(0.07), blurRadius: 28, offset: const Offset(0, 14))],
      ),
      child: Column(
        children: [
          _fieldLabel('Email Address'),
          const SizedBox(height: 8),
          TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: _inputDecoration(hint: 'Enter your email', icon: Icons.email_outlined)),
          const SizedBox(height: 18),
          Row(
            children: [
              _fieldLabel('Password'),
              const Spacer(),
              InkWell(onTap: forgotPassword, child: Text('Forgot?', style: GoogleFonts.inter(fontSize: 13, color: primaryBlue, fontWeight: FontWeight.w800))),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: passwordController,
            obscureText: hidePassword,
            decoration: _inputDecoration(
              hint: 'Enter your password',
              icon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                icon: Icon(hidePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => hidePassword = !hidePassword),
              ),
            ),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: rememberMe,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text('Keep me logged in', style: GoogleFonts.inter(fontSize: 14, color: textDark)),
            onChanged: (value) => setState(() => rememberMe = value ?? false),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [primaryBlue, cyanBlue]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: primaryBlue.withOpacity(0.22), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: ElevatedButton(
              onPressed: isLoading ? null : loginCustomer,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: isLoading
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : Text('Login', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(16)),
            child: Text('Use your registered WaterPure customer account.', textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 12, color: primaryBlue, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(text.toUpperCase(), style: GoogleFonts.inter(fontSize: 12, letterSpacing: 1.3, color: textMuted, fontWeight: FontWeight.w900)),
    );
  }

  InputDecoration _inputDecoration({required String hint, required IconData icon, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: textMuted),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF2F6FB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD8E1EF))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD8E1EF))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
    );
  }

  Widget _createAccountSection() {
    return Center(
      child: Column(
        children: [
          Text("Don't have a customer account?", style: GoogleFonts.inter(fontSize: 14, color: textMuted)),
          TextButton(
            onPressed: isLoading ? null : createAccount,
            child: Text('Register Account', style: GoogleFonts.inter(color: primaryBlue, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _RegisterResult {
  final String email;
  final String password;

  const _RegisterResult({required this.email, required this.password});
}

class _CustomerRegisterDialog extends StatefulWidget {
  const _CustomerRegisterDialog();

  @override
  State<_CustomerRegisterDialog> createState() => _CustomerRegisterDialogState();
}

class _CustomerRegisterDialogState extends State<_CustomerRegisterDialog> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool registering = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> registerCustomer() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final address = addressController.text.trim();
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      showDialogMessage('Please fill in all required fields.');
      return;
    }

    if (password.length < 6) {
      showDialogMessage('Password must be at least 6 characters.');
      return;
    }

    if (password != confirmPassword) {
      showDialogMessage('Passwords do not match.');
      return;
    }

    setState(() => registering = true);

    try {
      // Create user in Firebase Authentication
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password
      );

      final user = credential.user;

      if (user == null) {
        showDialogMessage('Account creation failed. Please try again.');
        setState(() => registering = false);
        return;
      }

      // Update display name
      await user.updateDisplayName(name);

      // Send email verification
      await user.sendEmailVerification();

      // Save to Firestore
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'role': 'customer',
        'status': 'active',
        'emailVerified': false,
        'totalGallons': 0,
        'creditBalance': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      // Return success with email and password
      Navigator.of(context).pop(_RegisterResult(email: email, password: password));

    } on FirebaseAuthException catch (e) {
      String message = 'Account creation failed.';
      if (e.code == 'email-already-in-use') {
        message = 'This email is already registered. Please use a different email.';
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email address.';
      } else if (e.code == 'weak-password') {
        message = 'Password is too weak. Use at least 6 characters.';
      } else if (e.code == 'operation-not-allowed') {
        message = 'Email/Password sign-up is disabled. Please contact support.';
      } else if (e.code == 'network-request-failed') {
        message = 'No internet connection. Please check your network.';
      } else {
        message = 'Error: ${e.message}';
      }
      showDialogMessage(message);
      setState(() => registering = false);
    } catch (e) {
      showDialogMessage('Something went wrong: ${e.toString()}');
      setState(() => registering = false);
    }
  }

  void showDialogMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: const TextStyle(fontSize: 14))),
    );
  }

  InputDecoration registerInputDecoration({required String label, required IconData icon, Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: textMuted),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF7F9FB),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFD8E1EF))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('Register Account', style: GoogleFonts.manrope(fontWeight: FontWeight.w900, color: textDark)),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 390,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: registerInputDecoration(label: 'Full Name *', icon: Icons.person_outline),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: registerInputDecoration(label: 'Email Address *', icon: Icons.email_outlined),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: registerInputDecoration(label: 'Phone Number (Optional)', icon: Icons.phone_outlined),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: addressController,
                maxLines: 2,
                decoration: registerInputDecoration(label: 'Address (Optional)', icon: Icons.location_on_outlined),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passwordController,
                obscureText: hidePassword,
                decoration: registerInputDecoration(
                  label: 'Password *',
                  icon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(hidePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: textMuted),
                    onPressed: () => setState(() => hidePassword = !hidePassword),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: confirmPasswordController,
                obscureText: hideConfirmPassword,
                decoration: registerInputDecoration(
                  label: 'Confirm Password *',
                  icon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(hideConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: textMuted),
                    onPressed: () => setState(() => hideConfirmPassword = !hideConfirmPassword),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(14)),
                child: Text(
                  'Password must be at least 6 characters.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 12, color: primaryBlue, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: registering ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: registering ? null : registerCustomer,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryBlue,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: registering
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Create Account'),
        ),
      ],
    );
  }
}
