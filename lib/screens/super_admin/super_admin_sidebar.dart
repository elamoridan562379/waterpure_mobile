import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../auth/login_screen.dart';
import 'super_admin_dashboard.dart';
import 'manage_client_accounts_screen.dart';
import 'manage_users_screen.dart';
import 'configure_modules_screen.dart';
import 'manage_subscriptions_screen.dart';

class SuperAdminSidebar extends StatelessWidget {
  final int activeIndex;

  const SuperAdminSidebar({super.key, required this.activeIndex});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color textMuted = Color(0xFF5D6B82);

  void _go(BuildContext context, int index) {
    if (index == activeIndex) return;

    Widget page;
    switch (index) {
      case 0:
        page = const SuperAdminDashboard();
        break;
      case 1:
        page = const ManageClientAccountsScreen();
        break;
      case 2:
        page = const ManageUsersScreen();
        break;
      case 3:
        page = const ConfigureModulesScreen();
        break;
      case 4:
        page = const ManageSubscriptionsScreen();
        break;
      default:
        page = const SuperAdminDashboard();
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  void _logout(BuildContext context) {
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
      padding: const EdgeInsets.fromLTRB(22, 26, 18, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.04),
            blurRadius: 22,
            offset: const Offset(5, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [primaryBlue, cyanBlue]),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.water_drop_outlined, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WaterPure',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: primaryBlue,
                      ),
                    ),
                    Text(
                      'SUPER ADMIN',
                      maxLines: 1,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        letterSpacing: 1.7,
                        fontWeight: FontWeight.w900,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 46),
          _AdminNavItem(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            active: activeIndex == 0,
            onTap: () => _go(context, 0),
          ),
          _AdminNavItem(
            icon: Icons.storefront_outlined,
            label: 'Manage Client\nAccounts',
            active: activeIndex == 1,
            onTap: () => _go(context, 1),
          ),
          _AdminNavItem(
            icon: Icons.groups_2_outlined,
            label: 'Manage Users',
            active: activeIndex == 2,
            onTap: () => _go(context, 2),
          ),
          _AdminNavItem(
            icon: Icons.tune_rounded,
            label: 'Configure Modules',
            active: activeIndex == 3,
            onTap: () => _go(context, 3),
          ),
          _AdminNavItem(
            icon: Icons.credit_card_outlined,
            label: 'Manage\nSubscriptions',
            active: activeIndex == 4,
            onTap: () => _go(context, 4),
          ),
          const Spacer(),
          Divider(color: Colors.grey.shade200),
          _AdminNavItem(
            icon: Icons.logout_rounded,
            label: 'Sign Out',
            active: false,
            isLogout: true,
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}

class _AdminNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool isLogout;
  final VoidCallback onTap;

  const _AdminNavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.isLogout = false,
  });

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);
  static const Color danger = Color(0xFFBA1A1A);

  @override
  Widget build(BuildContext context) {
    final itemColor = isLogout ? danger : active ? primaryBlue : textMuted;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: active ? const Color(0xFFEAF2FF) : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: active
                  ? const Border(right: BorderSide(color: primaryBlue, width: 4))
                  : null,
            ),
            child: Row(
              children: [
                Icon(icon, color: itemColor, size: 23),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      height: 1.15,
                      color: active ? primaryBlue : isLogout ? danger : textDark.withOpacity(0.72),
                      fontWeight: active ? FontWeight.w900 : FontWeight.w700,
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
