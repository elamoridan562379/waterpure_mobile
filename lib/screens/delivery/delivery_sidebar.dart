import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/web_user_session.dart';
import '../auth/login_screen.dart';

class DeliverySidebar extends StatelessWidget {
  const DeliverySidebar({super.key});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color textMuted = Color(0xFF5D6B82);

  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    WebUserSession.clear();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 270,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(4, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [primaryBlue, cyanBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.water_drop_outlined, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WaterPure',
                    style: GoogleFonts.manrope(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: primaryBlue,
                    ),
                  ),
                  Text(
                    'DELIVERY RIDER',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w900,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 46),
          _NavItem(
            icon: Icons.delivery_dining_rounded,
            label: 'My Deliveries',
            active: true,
            onTap: () {},
          ),
          _NavItem(
            icon: Icons.location_on_outlined,
            label: WebUserSession.stationName,
            active: false,
            onTap: () {},
          ),
          const Spacer(),
          Divider(color: Colors.grey.shade200),
          InkWell(
            onTap: () => logout(context),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              child: Row(
                children: [
                  const Icon(Icons.logout_rounded, color: Colors.red),
                  const SizedBox(width: 12),
                  Text(
                    'Sign Out',
                    style: GoogleFonts.inter(
                      color: Colors.red,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: active ? const Color(0xFFEAF2FF) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: active
                  ? const Border(
                      right: BorderSide(color: Color(0xFF0052D4), width: 4),
                    )
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: active
                      ? const Color(0xFF0052D4)
                      : const Color(0xFF5D6B82),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w800,
                      color: active
                          ? const Color(0xFF0052D4)
                          : const Color(0xFF5D6B82),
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
