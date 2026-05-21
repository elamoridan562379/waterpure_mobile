import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/web_user_session.dart';
import '../cashier/cashier_dashboard.dart';
import '../delivery/delivery_dashboard.dart';
import '../owner/owner_dashboard.dart';
import '../super_admin/super_admin_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

enum UserRole {
  superAdmin,
  owner,
  cashier,
  delivery,
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController =
  TextEditingController(text: 'owner@waterpure.com');
  final TextEditingController passwordController =
  TextEditingController(text: '12345678');

  bool rememberMe = false;
  bool showPassword = false;
  bool isLoading = false;
  UserRole selectedRole = UserRole.owner;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  String get roleName {
    switch (selectedRole) {
      case UserRole.superAdmin:
        return 'Super Admin';
      case UserRole.owner:
        return 'Owner';
      case UserRole.cashier:
        return 'Cashier';
      case UserRole.delivery:
        return 'Delivery Rider';
    }
  }

  String get expectedRoleKey {
    switch (selectedRole) {
      case UserRole.superAdmin:
        return 'super_admin';
      case UserRole.owner:
        return 'owner';
      case UserRole.cashier:
        return 'cashier';
      case UserRole.delivery:
        return 'delivery';
    }
  }

  String normalizeRole(dynamic value) {
    final raw = (value ?? '').toString().trim().toLowerCase();
    if (raw == 'superadmin' ||
        raw == 'super admin' ||
        raw == 'super_admin' ||
        raw == 'admin') {
      return 'super_admin';
    }
    if (raw == 'owner' || raw == 'station owner') return 'owner';
    if (raw == 'cashier') return 'cashier';
    if (raw == 'delivery' ||
        raw == 'delivery rider' ||
        raw == 'rider' ||
        raw == 'driver') {
      return 'delivery';
    }
    return raw;
  }

  Future<void> login() async {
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
        password: password,
      );

      final uid = credential.user?.uid;

      if (uid == null) {
        showMessage('Login failed. User ID not found.');
        setState(() => isLoading = false);
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!userDoc.exists) {
        await FirebaseAuth.instance.signOut();
        showMessage('User profile not found in Firestore users collection.');
        setState(() => isLoading = false);
        return;
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      final dbRole = normalizeRole(userData['role']);
      final selected = expectedRoleKey;
      final status = (userData['status'] ?? 'active').toString().toLowerCase();

      // Role validation
      if (dbRole != selected) {
        await FirebaseAuth.instance.signOut();
        showMessage(
          'This account is registered as ${userData['role'] ?? 'unknown'}, not $roleName.',
        );
        setState(() => isLoading = false);
        return;
      }

      // Status validation
      if (status != 'active') {
        await FirebaseAuth.instance.signOut();
        showMessage('This account is not active. Please contact the Super Admin.');
        setState(() => isLoading = false);
        return;
      }

      // Save user session
      WebUserSession.setUser(
        uid: uid,
        name: (userData['name'] ?? userData['fullName'] ?? roleName).toString(),
        email: (userData['email'] ?? email).toString(),
        role: dbRole,
        stationId: (userData['stationId'] ?? userData['station'] ?? 'station_alpha').toString(),
        stationName: (userData['stationName'] ??
            userData['assignedStation'] ??
            userData['station'] ??
            'Station Alpha')
            .toString(),
      );

      if (!mounted) return;

      // Navigate based on role
      Widget destination;

      switch (dbRole) {
        case 'super_admin':
          destination = const SuperAdminDashboard();
          break;
        case 'owner':
          destination = const OwnerDashboard();
          break;
        case 'cashier':
          destination = const CashierDashboard();
          break;
        case 'delivery':
          destination = const DeliveryDashboard();
          break;
        default:
          await FirebaseAuth.instance.signOut();
          showMessage('Invalid role: $dbRole');
          setState(() => isLoading = false);
          return;
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => destination),
            (route) => false,
      );

    } on FirebaseAuthException catch (e) {
      showMessage(authErrorMessage(e));
    } catch (e) {
      showMessage('Login failed: $e');
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  String authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found for this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'invalid-email':
        return 'Invalid email format.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }

  Future<void> resetPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      showMessage('Enter your email first before using forgot password.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      showMessage('Password reset link sent to $email.');
    } catch (e) {
      showMessage('Password reset failed: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void setRole(UserRole role) {
    setState(() {
      selectedRole = role;

      if (role == UserRole.superAdmin) {
        emailController.text = 'superadmin@waterpure.com';
      } else if (role == UserRole.owner) {
        emailController.text = 'owner@waterpure.com';
      } else if (role == UserRole.cashier) {
        emailController.text = 'cashier@waterpure.com';
      } else {
        emailController.text = 'rider@waterpure.com';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isWideScreen = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      body: Row(
        children: [
          if (isWideScreen) const Expanded(child: _BrandPanel()),
          Expanded(
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isWideScreen) const _MobileLogoHeader(),
                        Text(
                          'Welcome back',
                          style: GoogleFonts.manrope(
                            fontSize: 32,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF191C1E),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Select your role, then login using your Firebase account.',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            height: 1.5,
                            color: const Color(0xFF434654),
                          ),
                        ),
                        const SizedBox(height: 36),
                        _LoginCard(
                          emailController: emailController,
                          passwordController: passwordController,
                          rememberMe: rememberMe,
                          showPassword: showPassword,
                          selectedRole: selectedRole,
                          isLoading: isLoading,
                          onRememberChanged: (value) {
                            setState(() => rememberMe = value ?? false);
                          },
                          onShowPasswordChanged: () {
                            setState(() => showPassword = !showPassword);
                          },
                          onRoleChanged: setRole,
                          onLogin: login,
                          onForgotPassword: resetPassword,
                        ),
                        const SizedBox(height: 28),
                        Center(
                          child: Text(
                            'Super Admin creates Owner, Cashier, and Delivery Rider accounts with assigned station.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              color: const Color(0xFF5D6B82),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 34),
                        const _FooterLinks(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
      padding: const EdgeInsets.all(48),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0052D4), Color(0xFF00D2FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            bottom: 35,
            child: Icon(
              Icons.waves,
              size: 270,
              color: Colors.white.withOpacity(0.20),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _WaterPureLogo(isDarkBackground: true),
              const Spacer(),
              Text(
                'Water delivery made clear and trackable.',
                style: GoogleFonts.manrope(
                  fontSize: 34,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Role-based access for Super Admin, Owner, Cashier, and Delivery Rider.',
                style: GoogleFonts.inter(
                  fontSize: 17,
                  height: 1.5,
                  color: Colors.white.withOpacity(0.92),
                ),
              ),
              const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}

class _MobileLogoHeader extends StatelessWidget {
  const _MobileLogoHeader();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 48),
      child: Center(
        child: Column(children: [_WaterPureLogo(isDarkBackground: false)]),
      ),
    );
  }
}

class _WaterPureLogo extends StatelessWidget {
  final bool isDarkBackground;

  const _WaterPureLogo({required this.isDarkBackground});

  @override
  Widget build(BuildContext context) {
    final Color iconColor =
    isDarkBackground ? Colors.white : const Color(0xFF003DA2);
    final Color textColor =
    isDarkBackground ? Colors.white : const Color(0xFF191C1E);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 56,
          width: 56,
          decoration: BoxDecoration(
            color: isDarkBackground ? Colors.white.withOpacity(0.20) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isDarkBackground
                ? []
                : [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(Icons.water_drop_outlined, color: iconColor, size: 34),
        ),
        const SizedBox(width: 14),
        Text(
          'WaterPure',
          style: GoogleFonts.manrope(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

class _LoginCard extends StatelessWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool rememberMe;
  final bool showPassword;
  final bool isLoading;
  final UserRole selectedRole;
  final ValueChanged<bool?> onRememberChanged;
  final VoidCallback onShowPasswordChanged;
  final ValueChanged<UserRole> onRoleChanged;
  final VoidCallback onLogin;
  final VoidCallback onForgotPassword;

  const _LoginCard({
    required this.emailController,
    required this.passwordController,
    required this.rememberMe,
    required this.showPassword,
    required this.isLoading,
    required this.selectedRole,
    required this.onRememberChanged,
    required this.onShowPasswordChanged,
    required this.onRoleChanged,
    required this.onLogin,
    required this.onForgotPassword,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(34),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0xFFC3C6D7).withOpacity(0.35)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0052D4).withOpacity(0.08),
            blurRadius: 50,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        children: [
          _InputLabel(
            label: 'Email Address',
            child: TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: _inputDecoration(
                hint: 'rider@waterpure.com',
                icon: Icons.mail_outline,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _InputLabel(
            label: 'Password',
            trailing: TextButton(
              onPressed: onForgotPassword,
              child: const Text('Forgot?'),
            ),
            child: TextField(
              controller: passwordController,
              obscureText: !showPassword,
              decoration: _inputDecoration(
                hint: '••••••••',
                icon: Icons.lock_outline,
                suffixIcon: IconButton(
                  onPressed: onShowPasswordChanged,
                  icon: Icon(
                    showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Checkbox(
                value: rememberMe,
                onChanged: onRememberChanged,
                activeColor: const Color(0xFF003DA2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
              ),
              Text(
                'Keep me logged in',
                style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF434654)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 58,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0052D4), Color(0xFF00D2FF)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0052D4).withOpacity(0.25),
                    blurRadius: 25,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : onLogin,
                icon: isLoading
                    ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
                    : const Icon(Icons.arrow_forward),
                label: Text(isLoading ? 'Logging in...' : 'Login'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white,
                  disabledBackgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  textStyle: GoogleFonts.manrope(fontSize: 18, fontWeight: FontWeight.w800),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 34),
          Row(
            children: [
              const Expanded(child: Divider(color: Color(0xFFE0E3E5))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'SELECT ROLE',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF737686),
                  ),
                ),
              ),
              const Expanded(child: Divider(color: Color(0xFFE0E3E5))),
            ],
          ),
          const SizedBox(height: 22),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.65,
            children: [
              _RoleButton(
                title: 'Super Admin',
                icon: Icons.admin_panel_settings_outlined,
                selected: selectedRole == UserRole.superAdmin,
                onTap: () => onRoleChanged(UserRole.superAdmin),
              ),
              _RoleButton(
                title: 'Owner',
                icon: Icons.storefront_outlined,
                selected: selectedRole == UserRole.owner,
                onTap: () => onRoleChanged(UserRole.owner),
              ),
              _RoleButton(
                title: 'Cashier',
                icon: Icons.badge_outlined,
                selected: selectedRole == UserRole.cashier,
                onTap: () => onRoleChanged(UserRole.cashier),
              ),
              _RoleButton(
                title: 'Delivery',
                icon: Icons.delivery_dining_outlined,
                selected: selectedRole == UserRole.delivery,
                onTap: () => onRoleChanged(UserRole.delivery),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFF737686)),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF2F4F6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF003DA2), width: 1.4),
      ),
    );
  }
}

class _InputLabel extends StatelessWidget {
  final String label;
  final Widget child;
  final Widget? trailing;

  const _InputLabel({required this.label, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(
              label.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 12,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF737686),
              ),
            ),
            const Spacer(),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _RoleButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleButton({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFEAF2FF) : const Color(0xFFF2F4F6),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? const Color(0xFF0052D4) : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: selected ? const Color(0xFF0052D4) : const Color(0xFF737686)),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected ? const Color(0xFF0052D4) : const Color(0xFF434654),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterLinks extends StatelessWidget {
  const _FooterLinks();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 20,
        runSpacing: 10,
        children: [
          Text('Terms', style: GoogleFonts.inter(color: const Color(0xFF737686), fontWeight: FontWeight.w600)),
          Text('Privacy', style: GoogleFonts.inter(color: const Color(0xFF737686), fontWeight: FontWeight.w600)),
          Text('Support', style: GoogleFonts.inter(color: const Color(0xFF737686), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
