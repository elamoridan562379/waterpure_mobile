import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'customer_confirm_payment_screen.dart';
import 'customer_dashboard.dart';
import 'customer_login_screen.dart';
import 'customer_place_order_screen.dart';
import 'customer_track_delivery_screen.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);
  static const Color danger = Color(0xFFBA1A1A);

  User? get currentUser => FirebaseAuth.instance.currentUser;

  Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('customer_logged_in');
    await prefs.remove('customer_email');
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const CustomerLoginScreen()),
      (route) => false,
    );
  }

  void showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void goHome(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CustomerDashboard()),
    );
  }

  void goOrder(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CustomerPlaceOrderScreen()),
    );
  }

  void goPayment(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CustomerConfirmPaymentScreen()),
    );
  }

  void goTrack(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CustomerTrackDeliveryScreen()),
    );
  }

  String initialsFromName(String name) {
    final parts = name.trim().split(RegExp(r'\\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'C';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }

  Future<void> editProfile(BuildContext context, Map<String, dynamic> data) async {
    final user = currentUser;
    if (user == null) return;

    final nameController = TextEditingController(text: (data['name'] ?? '').toString());
    final phoneController = TextEditingController(text: (data['phone'] ?? '').toString());
    final addressController = TextEditingController(text: (data['address'] ?? '').toString());

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool saving = false;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> saveProfile() async {
              final name = nameController.text.trim();
              final phone = phoneController.text.trim();
              final address = addressController.text.trim();

              if (name.isEmpty) {
                showMessage(context, 'Name is required.');
                return;
              }

              setDialogState(() => saving = true);
              try {
                await user.updateDisplayName(name);
                await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
                  'uid': user.uid,
                  'name': name,
                  'email': user.email ?? data['email'] ?? '',
                  'phone': phone,
                  'address': address,
                  'role': 'customer',
                  'updatedAt': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));

                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                showMessage(context, 'Profile updated successfully.');
              } catch (e) {
                showMessage(context, 'Unable to update profile. Please try again.');
              }
              if (dialogContext.mounted) setDialogState(() => saving = false);
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              title: Text(
                'Edit Profile',
                style: GoogleFonts.manrope(fontWeight: FontWeight.w900),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: _dialogInputDecoration('Full Name', Icons.person_outline),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: _dialogInputDecoration('Phone Number', Icons.phone_outlined),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressController,
                      minLines: 2,
                      maxLines: 3,
                      decoration: _dialogInputDecoration('Default Address', Icons.location_on_outlined),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving ? null : saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
  }

  InputDecoration _dialogInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: const Color(0xFFF7F9FB),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD8E1EF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primaryBlue, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = currentUser;

    if (user == null) {
      return const CustomerLoginScreen();
    }

    final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

    return Scaffold(
      backgroundColor: background,
      bottomNavigationBar: _bottomNavigation(context),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: userRef.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data?.data() ?? {};
            final name = (data['name'] ?? user.displayName ?? 'Customer').toString();
            final email = (data['email'] ?? user.email ?? '').toString();
            final phone = (data['phone'] ?? 'No phone number yet').toString();
            final address = (data['address'] ?? 'No address yet').toString();
            final totalGallons = _asNum(data['totalGallons']);
            final creditBalance = _asNum(data['creditBalance']);
            final initials = initialsFromName(name);

            return Column(
              children: [
                _topBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 34, 22, 30),
                    child: Column(
                      children: [
                        _profileHeader(context, name, initials, data),
                        const SizedBox(height: 34),
                        _personalInfoCard(email: email, phone: phone, address: address),
                        const SizedBox(height: 22),
                        _orderHistoryCard(context),
                        const SizedBox(height: 22),
                        _summaryTiles(totalGallons: totalGallons, creditBalance: creditBalance),
                        const SizedBox(height: 42),
                        _logoutButton(context),
                        const SizedBox(height: 28),
                        Text(
                          'APP VERSION 2.4.0 (STABLE)',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            letterSpacing: 1.2,
                            color: textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  num _asNum(dynamic value) {
    if (value is num) return value;
    if (value is String) return num.tryParse(value) ?? 0;
    return 0;
  }

  Widget _topBar(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.water_drop_outlined, color: primaryBlue, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Customer Dashboard',
              style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w900, color: primaryBlue),
            ),
          ),
          IconButton(
            onPressed: () => showMessage(context, 'No new notifications.'),
            icon: const Icon(Icons.notifications_none_rounded),
            color: primaryBlue,
          ),
        ],
      ),
    );
  }

  Widget _profileHeader(BuildContext context, String name, String initials, Map<String, dynamic> data) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 108,
              width: 108,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 5),
                gradient: const LinearGradient(colors: [Color(0xFF9CECFB), Color(0xFFEAF2FF)]),
                boxShadow: [
                  BoxShadow(
                    color: primaryBlue.withOpacity(0.14),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  initials,
                  style: GoogleFonts.manrope(fontSize: 30, fontWeight: FontWeight.w900, color: primaryBlue),
                ),
              ),
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: InkWell(
                onTap: () => editProfile(context, data),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: primaryBlue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: primaryBlue.withOpacity(0.24),
                        blurRadius: 14,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.edit_rounded, color: Colors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Text(
          name,
          textAlign: TextAlign.center,
          style: GoogleFonts.manrope(fontSize: 30, fontWeight: FontWeight.w900, color: textDark),
        ),
      ],
    );
  }

  Widget _personalInfoCard({required String email, required String phone, required String address}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PERSONAL INFORMATION',
            style: GoogleFonts.inter(fontSize: 14, letterSpacing: 2, color: primaryBlue, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 24),
          _ProfileInfoRow(icon: Icons.email_outlined, label: 'EMAIL ADDRESS', value: email),
          const SizedBox(height: 26),
          _ProfileInfoRow(icon: Icons.phone_outlined, label: 'PHONE NUMBER', value: phone),
          const SizedBox(height: 26),
          _ProfileInfoRow(icon: Icons.location_on_outlined, label: 'DEFAULT ADDRESS', value: address),
        ],
      ),
    );
  }

  Widget _orderHistoryCard(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: () => goTrack(context),
        borderRadius: BorderRadius.circular(26),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(26),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [primaryBlue, cyanBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: primaryBlue.withOpacity(0.20),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.history_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order History', style: GoogleFonts.manrope(fontSize: 24, fontWeight: FontWeight.w900, color: textDark)),
                    const SizedBox(height: 4),
                    Text('View your recent deliveries', style: GoogleFonts.inter(fontSize: 16, color: textMuted, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: textMuted, size: 34),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryTiles({required num totalGallons, required num creditBalance}) {
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(title: 'TOTAL GALLONS', value: '${totalGallons.toStringAsFixed(0)} Gal', icon: Icons.local_drink_outlined),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _SummaryTile(title: 'CREDIT BALANCE', value: '₱${creditBalance.toStringAsFixed(2)}', icon: Icons.payments_outlined),
        ),
      ],
    );
  }

  Widget _logoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: OutlinedButton.icon(
        onPressed: () => logout(context),
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Logout'),
        style: OutlinedButton.styleFrom(
          foregroundColor: danger,
          side: const BorderSide(color: danger),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _bottomNavigation(BuildContext context) {
    return Container(
      height: 86,
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(26), topRight: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.12),
            blurRadius: 24,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _BottomNavItem(icon: Icons.home_outlined, label: 'Home', active: false, onTap: () => goHome(context)),
          _BottomNavItem(icon: Icons.local_drink_outlined, label: 'Order', active: false, onTap: () => goOrder(context)),
          _BottomNavItem(icon: Icons.payments_outlined, label: 'Payment', active: false, onTap: () => goPayment(context)),
          _BottomNavItem(icon: Icons.local_shipping_outlined, label: 'Track', active: false, onTap: () => goTrack(context)),
          _BottomNavItem(icon: Icons.person_outline, label: 'Profile', active: true, onTap: () {}),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: const Color(0xFFEAF0F8)),
      boxShadow: [
        BoxShadow(
          color: primaryBlue.withOpacity(0.06),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
      ],
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({required this.icon, required this.label, required this.value});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          height: 58,
          width: 58,
          decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: primaryBlue, size: 30),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GoogleFonts.inter(fontSize: 12, letterSpacing: 1.2, color: textMuted, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text(
                value.isEmpty ? 'Not set' : value,
                softWrap: true,
                overflow: TextOverflow.visible,
                style: GoogleFonts.manrope(fontSize: 20, height: 1.25, color: textDark, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _SummaryTile({required this.title, required this.value, required this.icon});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textMuted = Color(0xFF5D6B82);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEAF0F8)),
        boxShadow: [
          BoxShadow(color: primaryBlue.withOpacity(0.05), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -8, bottom: -10, child: Icon(icon, size: 58, color: primaryBlue.withOpacity(0.14))),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.inter(fontSize: 11, letterSpacing: 1.1, color: textMuted, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Text(value, style: GoogleFonts.manrope(fontSize: 20, color: primaryBlue, fontWeight: FontWeight.w900)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _BottomNavItem({required this.icon, required this.label, required this.active, required this.onTap});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textMuted = Color(0xFF9AA8BA);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? primaryBlue : textMuted, size: 28),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: active ? FontWeight.w900 : FontWeight.w600, color: active ? primaryBlue : textMuted)),
            const SizedBox(height: 3),
            Container(width: 5, height: 5, decoration: BoxDecoration(color: active ? primaryBlue : Colors.transparent, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }
}
