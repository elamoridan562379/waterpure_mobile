import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../auth/login_screen.dart';
import 'cashier_dashboard.dart';
import 'cashier_monitor_stocks_screen.dart';
import 'cashier_record_sale_screen.dart';
import 'cashier_confirm_payment_screen.dart';
import 'cashier_generate_receipt_screen.dart';

class CashierSidebar extends StatelessWidget {
  final int activeIndex;
  const CashierSidebar({super.key, required this.activeIndex});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color textMuted = Color(0xFF5D6B82);

  void _go(BuildContext context, int index) {
    if (index == activeIndex) return;
    final pages = <Widget>[
      const CashierDashboard(),
      const CashierMonitorStocksScreen(),
      const CashierRecordSaleScreen(),
      const CashierConfirmPaymentScreen(),
      const CashierGenerateReceiptScreen(),
    ];
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => pages[index]),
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
      width: 250,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(5, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Row(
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WaterPure',
                      style: GoogleFonts.manrope(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: primaryBlue,
                      ),
                    ),
                    Text(
                      'STATION MANAGER',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        letterSpacing: 1.7,
                        color: textMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 46),
          CashierNavItem(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            active: activeIndex == 0,
            onTap: () => _go(context, 0),
          ),
          CashierNavItem(
            icon: Icons.inventory_2_outlined,
            label: 'Monitor Stocks',
            active: activeIndex == 1,
            onTap: () => _go(context, 1),
          ),
          CashierNavItem(
            icon: Icons.shopping_cart_outlined,
            label: 'Record Sale',
            active: activeIndex == 2,
            onTap: () => _go(context, 2),
          ),
          CashierNavItem(
            icon: Icons.payments_outlined,
            label: 'Confirm Payment',
            active: activeIndex == 3,
            onTap: () => _go(context, 3),
          ),
          CashierNavItem(
            icon: Icons.receipt_long_outlined,
            label: 'Generate Receipt',
            active: activeIndex == 4,
            onTap: () => _go(context, 4),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _go(context, 2),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('New Sale'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                textStyle: GoogleFonts.inter(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.grey.shade200),
          InkWell(
            onTap: () => _logout(context),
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

class CashierNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const CashierNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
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
              Icon(icon, color: active ? primaryBlue : textMuted, size: 23),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: active ? primaryBlue : textDark.withOpacity(0.72),
                    fontWeight: active ? FontWeight.w900 : FontWeight.w700,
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
