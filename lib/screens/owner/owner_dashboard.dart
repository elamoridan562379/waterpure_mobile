import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'manage_subscription_screen.dart';
import 'view_reports_screen.dart';
import 'monitor_stocks_screen.dart';
import '../auth/login_screen.dart';

class OwnerDashboard extends StatelessWidget {
  const OwnerDashboard({super.key});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color darkBlue = Color(0xFF003DA2);
  static const Color cyanBlue = Color(0xFF9CECFB);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);
  static const Color danger = Color(0xFFBA1A1A);

  void logout(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  void showComingSoon(BuildContext context, String moduleName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$moduleName screen will be added next.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Row(
        children: [
          _sideBar(context),
          Expanded(
            child: Column(
              children: [
                _topBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        _summaryCards(),
                        const SizedBox(height: 32),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                children: [
                                  _salesOverview(),
                                  const SizedBox(height: 24),
                                  _criticalStockTable(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 32),
                            Expanded(
                              child: _quickManagement(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        onPressed: () {
          showComingSoon(context, 'Quick Add');
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _sideBar(BuildContext context) {
    return Container(
      width: 270,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 24),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFCFF),
        border: Border(
          right: BorderSide(color: Colors.grey.shade200),
        ),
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
                  boxShadow: [
                    BoxShadow(
                      color: primaryBlue.withOpacity(0.20),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.water_drop_outlined,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WaterPure',
                    style: GoogleFonts.manrope(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: primaryBlue,
                    ),
                  ),
                  Text(
                    'OWNER DASHBOARD',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w800,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 48),
          _OwnerNavItem(
            icon: Icons.dashboard_rounded,
            label: 'Dashboard',
            active: true,
            onTap: () {},
          ),
          _OwnerNavItem(
            icon: Icons.payments_outlined,
            label: 'Manage Subscription',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ManageSubscriptionScreen(),
                ),
              );
            },
          ),
          _OwnerNavItem(
            icon: Icons.insights_rounded,
            label: 'View Reports',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ViewReportsScreen(),
                ),
              );
            },
          ),
          _OwnerNavItem(
            icon: Icons.inventory_2_outlined,
            label: 'Monitor Stocks',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MonitorStocksScreen(),
                ),
              );
            },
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
                    'Logout',
                    style: GoogleFonts.inter(
                      color: Colors.red,
                      fontWeight: FontWeight.w700,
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

  Widget _topBar() {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, Owner',
                style: GoogleFonts.manrope(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                ),
              ),
              Text(
                'Monitoring Station #104 — Manila North',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                  color: textMuted,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
            color: textMuted,
          ),
          Container(
            height: 32,
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            color: Colors.grey.shade300,
          ),
          Text(
            'Owner',
            style: GoogleFonts.manrope(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: textDark,
            ),
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            radius: 20,
            backgroundColor: primaryBlue,
            child: Icon(Icons.person, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _summaryCards() {
    return Row(
      children: const [
        Expanded(
          child: _OwnerSummaryCard(
            title: 'Subscription',
            value: 'Premium',
            note: 'ACTIVE',
            icon: Icons.card_membership_rounded,
            valueColor: primaryBlue,
            noteColor: Colors.green,
          ),
        ),
        SizedBox(width: 24),
        Expanded(
          child: _OwnerSummaryCard(
            title: 'Daily Revenue',
            value: '₱12,450',
            note: '+14% from yesterday',
            icon: Icons.payments_outlined,
            valueColor: textDark,
            noteColor: Colors.green,
          ),
        ),
        SizedBox(width: 24),
        Expanded(
          child: _OwnerSummaryCard(
            title: 'Inventory Level',
            value: '842 units',
            note: '72% stock level',
            icon: Icons.inventory_rounded,
            valueColor: textDark,
            noteColor: primaryBlue,
            showProgress: true,
          ),
        ),
        SizedBox(width: 24),
        Expanded(
          child: _OwnerSummaryCard(
            title: 'Stock Alerts',
            value: '3',
            note: 'Items require attention',
            icon: Icons.warning_amber_rounded,
            valueColor: danger,
            noteColor: danger,
            dangerCard: true,
          ),
        ),
      ],
    );
  }

  Widget _salesOverview() {
    final List<double> heights = [0.40, 0.65, 0.45, 0.85, 0.55, 0.70, 0.30];
    final List<String> days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(34),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sales Overview',
                    style: GoogleFonts.manrope(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Revenue trends across all distribution channels',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: textMuted,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F4F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _ToggleLabel(label: 'Daily', active: true),
                    _ToggleLabel(label: 'Weekly', active: false),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 34),
          SizedBox(
            height: 260,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(heights.length, (index) {
                final bool peak = index == 3;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.bottomCenter,
                              children: [
                                FractionallySizedBox(
                                  heightFactor: heights[index],
                                  widthFactor: 1,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: peak
                                          ? primaryBlue
                                          : const Color(0xFFEAF2FF),
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(8),
                                        topRight: Radius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                                if (peak)
                                  Positioned(
                                    top: -42,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: textDark,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        'Peak:\n₱15.2k',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          height: 1.2,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          days[index],
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            letterSpacing: 1.2,
                            color: textMuted,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _criticalStockTable() {
    final items = [
      StockAlertItem(
        itemName: '5-Gallon Blue Slim Bottles',
        inStock: 12,
        threshold: 50,
        status: 'CRITICAL',
      ),
      StockAlertItem(
        itemName: 'Carbon Filter Replacements',
        inStock: 4,
        threshold: 10,
        status: 'LOW STOCK',
      ),
      StockAlertItem(
        itemName: 'Seal Caps (1000ct)',
        inStock: 2,
        threshold: 5,
        status: 'LOW STOCK',
      ),
    ];

    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 26),
            child: Row(
              children: [
                Text(
                  'Critical Stock Inventory',
                  style: GoogleFonts.manrope(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {},
                  child: Text(
                    'Reorder All',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w800,
                      color: darkBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: const Color(0xFFF2F4F6),
            padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 16),
            child: Row(
              children: [
                _TableHeader('Item Name', flex: 3),
                _TableHeader('In Stock', flex: 1, center: true),
                _TableHeader('Threshold', flex: 1, center: true),
                _TableHeader('Status', flex: 1, alignRight: true),
              ],
            ),
          ),
          ...items.map((item) => _StockAlertRow(item: item)),
        ],
      ),
    );
  }

  Widget _quickManagement(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'QUICK MANAGEMENT',
          style: GoogleFonts.inter(
            fontSize: 12,
            letterSpacing: 1.4,
            color: textMuted,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 26),
        _QuickManagementCard(
          icon: Icons.payments_outlined,
          title: 'Manage Subscription',
          subtitle: 'Billing & usage limits',
          borderColor: primaryBlue,
          iconBg: const Color(0xFFEAF2FF),
          iconColor: primaryBlue,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ManageSubscriptionScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        _QuickManagementCard(
          icon: Icons.insights_rounded,
          title: 'View Reports',
          subtitle: 'Revenue & analytics',
          borderColor: Colors.cyan,
          iconBg: const Color(0xFFE0FBFF),
          iconColor: Colors.cyan,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ViewReportsScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        _QuickManagementCard(
          icon: Icons.inventory_2_outlined,
          title: 'Monitor Stocks',
          subtitle: 'Inventory controls',
          borderColor: darkBlue,
          iconBg: const Color(0xFFEAF2FF),
          iconColor: darkBlue,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const MonitorStocksScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.94),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: const Color(0xFFEAF0F8)),
      boxShadow: [
        BoxShadow(
          color: primaryBlue.withOpacity(0.06),
          blurRadius: 28,
          offset: const Offset(0, 14),
        ),
      ],
    );
  }
}

class _OwnerNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _OwnerNavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textMuted = Color(0xFF5D6B82);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(
            color: active ? primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: active
                ? [
              BoxShadow(
                color: primaryBlue.withOpacity(0.22),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ]
                : [],
          ),
          child: Row(
            children: [
              Icon(icon, color: active ? Colors.white : textMuted),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : const Color(0xFF334155),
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

class _OwnerSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String note;
  final IconData icon;
  final Color valueColor;
  final Color noteColor;
  final bool showProgress;
  final bool dangerCard;

  const _OwnerSummaryCard({
    required this.title,
    required this.value,
    required this.note,
    required this.icon,
    required this.valueColor,
    required this.noteColor,
    this.showProgress = false,
    this.dangerCard = false,
  });

  static const Color primaryBlue = Color(0xFF0052D4);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: dangerCard ? const Color(0xFFFFD6D6) : const Color(0xFFEAF0F8),
        ),
        boxShadow: [
          BoxShadow(
            color: dangerCard
                ? Colors.red.withOpacity(0.05)
                : primaryBlue.withOpacity(0.06),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            bottom: -18,
            child: Icon(
              icon,
              size: 90,
              color: valueColor.withOpacity(0.06),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                  color: dangerCard ? Colors.red : const Color(0xFF737686),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: GoogleFonts.manrope(
                  fontSize: value.length > 8 ? 28 : 34,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                ),
              ),
              const SizedBox(height: 14),
              if (showProgress)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: 0.72,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFECEEF0),
                    valueColor: const AlwaysStoppedAnimation(primaryBlue),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: note == 'ACTIVE'
                        ? const Color(0xFFE9FBEF)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    note,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: noteColor,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToggleLabel extends StatelessWidget {
  final String label;
  final bool active;

  const _ToggleLabel({
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        boxShadow: active
            ? [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ]
            : [],
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: active ? const Color(0xFF003DA2) : const Color(0xFF737686),
        ),
      ),
    );
  }
}

class StockAlertItem {
  final String itemName;
  final int inStock;
  final int threshold;
  final String status;

  StockAlertItem({
    required this.itemName,
    required this.inStock,
    required this.threshold,
    required this.status,
  });
}

class _TableHeader extends StatelessWidget {
  final String text;
  final int flex;
  final bool center;
  final bool alignRight;

  const _TableHeader(
      this.text, {
        required this.flex,
        this.center = false,
        this.alignRight = false,
      });

  @override
  Widget build(BuildContext context) {
    TextAlign align = TextAlign.left;

    if (center) {
      align = TextAlign.center;
    } else if (alignRight) {
      align = TextAlign.right;
    }

    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: align,
        style: GoogleFonts.inter(
          fontSize: 12,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF737686),
        ),
      ),
    );
  }
}

class _StockAlertRow extends StatelessWidget {
  final StockAlertItem item;

  const _StockAlertRow({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final bool critical = item.status == 'CRITICAL';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 18),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFEAF0F8)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              item.itemName,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF191C1E),
              ),
            ),
          ),
          Expanded(
            child: Text(
              item.inStock.toString(),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15),
            ),
          ),
          Expanded(
            child: Text(
              item.threshold.toString(),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                decoration: BoxDecoration(
                  color: critical ? const Color(0xFFFFE4E8) : const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.status,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: critical ? Colors.red : Colors.orange.shade800,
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

class _QuickManagementCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color borderColor;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  const _QuickManagementCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.borderColor,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border(
              left: BorderSide(color: borderColor, width: 4),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0052D4).withOpacity(0.05),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 28,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.manrope(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF191C1E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: const Color(0xFF737686),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF737686),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
