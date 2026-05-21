import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'customer_confirm_payment_screen.dart';
import 'customer_login_screen.dart';
import 'customer_place_order_screen.dart';
import 'customer_track_delivery_screen.dart';
import 'customer_profile_screen.dart';

class CustomerDashboard extends StatelessWidget {
  const CustomerDashboard({super.key});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color darkBlue = Color(0xFF003DA2);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('customer_logged_in');
    await prefs.remove('customer_email');

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const CustomerLoginScreen(),
      ),
          (route) => false,
    );
  }

  void showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void goToPlaceOrder(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CustomerPlaceOrderScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      bottomNavigationBar: _bottomNav(context),
      body: SafeArea(
        child: Column(
          children: [
            _topHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _welcomeSection(),
                    const SizedBox(height: 30),
                    _quickActions(context),
                    const SizedBox(height: 30),
                    _recentOrder(context),
                    const SizedBox(height: 22),
                    _deliveryNotice(),
                    const SizedBox(height: 26),
                    _deliveryTrackingCard(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topHeader(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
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
          const Icon(
            Icons.water_drop_outlined,
            color: primaryBlue,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Customer Dashboard',
              style: GoogleFonts.manrope(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: primaryBlue,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              showMessage(context, 'No new notifications.');
            },
            icon: const Icon(Icons.notifications_none_rounded),
            color: textMuted,
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 22,
            backgroundColor: primaryBlue,
            child: Text(
              'C',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcomeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'GOOD MORNING',
          style: GoogleFonts.inter(
            fontSize: 13,
            letterSpacing: 1.8,
            color: primaryBlue,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Welcome, Customer',
          style: GoogleFonts.manrope(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: textDark,
          ),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: 0.68,
            minHeight: 4,
            backgroundColor: primaryBlue.withOpacity(0.18),
            valueColor: const AlwaysStoppedAnimation(primaryBlue),
          ),
        ),
      ],
    );
  }

  Widget _quickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: GoogleFonts.manrope(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: textDark,
          ),
        ),
        const SizedBox(height: 18),
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            onTap: () => goToPlaceOrder(context),
            borderRadius: BorderRadius.circular(28),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [primaryBlue, cyanBlue],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: primaryBlue.withOpacity(0.18),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Place Order',
                          style: GoogleFonts.manrope(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Get fresh water delivered',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    height: 64,
                    width: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.local_drink_outlined,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _SmallActionCard(
                icon: Icons.payments_outlined,
                title: 'Confirm\nPayment',
                iconBg: const Color(0xFFD9FBFF),
                iconColor: const Color(0xFF006875),
                onTap: () {
                  showMessage(context, 'Customer Confirm Payment screen next.');
                },
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: _SmallActionCard(
                icon: Icons.local_shipping_outlined,
                title: 'Track Delivery',
                iconBg: const Color(0xFFD9FBFF),
                iconColor: const Color(0xFF004B65),
                onTap: () {
                  showMessage(context, 'Track Delivery screen next.');
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _recentOrder(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(
              'Recent Order',
              style: GoogleFonts.manrope(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: textDark,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {
                showMessage(context, 'All orders screen next.');
              },
              child: Text(
                'View All',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: darkBlue,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: _cardDecoration(),
          child: Stack(
            children: [
              Positioned(
                right: -26,
                bottom: -30,
                child: Icon(
                  Icons.local_drink_outlined,
                  size: 120,
                  color: primaryBlue.withOpacity(0.04),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ORDER ID',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              letterSpacing: 1.8,
                              color: textMuted,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '#WP-1024',
                            style: GoogleFonts.manrope(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              color: textDark,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9FBEF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'PAID',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(
                        height: 58,
                        width: 58,
                        decoration: BoxDecoration(
                          color: const Color(0xFFECEEF0),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.water_drop_outlined,
                          color: primaryBlue,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mineral Water',
                              style: GoogleFonts.manrope(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '2 Units • 5 Gallon Refill',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Divider(color: Colors.grey.shade200),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        height: 9,
                        width: 9,
                        decoration: const BoxDecoration(
                          color: Colors.amber,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Preparing',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          color: Colors.orange.shade800,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: textMuted,
                        size: 30,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _deliveryNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFB3C5FF)),
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFD8E6FF),
              borderRadius: BorderRadius.circular(21),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: primaryBlue,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Delivery is available in your area today.',
              style: GoogleFonts.inter(
                fontSize: 16,
                height: 1.4,
                color: darkBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _deliveryTrackingCard(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: () {
          showMessage(context, 'Track Delivery screen next.');
        },
        borderRadius: BorderRadius.circular(28),
        child: Container(
          height: 230,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF75D5E8),
                Color(0xFF0052D4),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: primaryBlue.withOpacity(0.18),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: 0.18,
                  child: CustomPaint(
                    painter: _MapLinePainter(),
                  ),
                ),
              ),
              Positioned(
                top: 58,
                left: 110,
                child: _MapPin(),
              ),
              Positioned(
                top: 96,
                right: 88,
                child: _MapPin(),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Live Delivery Tracking',
                          style: GoogleFonts.manrope(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: textDark,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: primaryBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'ACTIVE',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomNav(BuildContext context) {
    return Container(
      height: 86,
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(26),
          topRight: Radius.circular(26),
        ),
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
          _BottomNavItem(
            icon: Icons.home_outlined,
            label: 'Home',
            active: true,
            onTap: () {},
          ),
          _BottomNavItem(
            icon: Icons.local_drink_outlined,
            label: 'Order',
            active: false,
            onTap: () => goToPlaceOrder(context),
          ),
          _BottomNavItem(
            icon: Icons.payments_outlined,
            label: 'Payment',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CustomerConfirmPaymentScreen(),
                ),
              );
            },
          ),
          _BottomNavItem(
            icon: Icons.local_shipping_outlined,
            label: 'Track',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CustomerTrackDeliveryScreen(),
                ),
              );
            },
          ),
          _BottomNavItem(
            icon: Icons.person_outline,
            label: 'Profile',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CustomerProfileScreen(),
                ),
              );
            },
          ),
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

class _SmallActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  const _SmallActionCard({
    required this.icon,
    required this.title,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  static const Color textDark = Color(0xFF191C1E);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          height: 160,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFEAF0F8)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0052D4).withOpacity(0.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 30,
                ),
              ),
              const Spacer(),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.manrope(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textMuted = Color(0xFF8A9AB3);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 62,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: active ? primaryBlue : textMuted,
              size: 27,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: active ? primaryBlue : textMuted,
                fontWeight: active ? FontWeight.w900 : FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: 4,
              width: 4,
              decoration: BoxDecoration(
                color: active ? primaryBlue : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      width: 26,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.90),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF0052D4), width: 3),
      ),
      child: const Center(
        child: Icon(
          Icons.location_on_rounded,
          color: Color(0xFF0052D4),
          size: 16,
        ),
      ),
    );
  }
}

class _MapLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final routePaint = Paint()
      ..color = const Color(0xFF0052D4)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final roadPath = Path()
      ..moveTo(20, 40)
      ..quadraticBezierTo(size.width * 0.45, 10, size.width - 30, 70)
      ..moveTo(40, size.height - 60)
      ..quadraticBezierTo(size.width * 0.50, 120, size.width - 20, 150)
      ..moveTo(70, 20)
      ..lineTo(150, size.height - 20)
      ..moveTo(size.width - 80, 20)
      ..lineTo(size.width - 140, size.height - 20);

    final routePath = Path()
      ..moveTo(120, 80)
      ..quadraticBezierTo(size.width * 0.52, 70, size.width - 100, 110);

    canvas.drawPath(roadPath, roadPaint);
    canvas.drawPath(routePath, routePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
