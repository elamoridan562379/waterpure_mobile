import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'view_reports_screen.dart';
import 'monitor_stocks_screen.dart';
import '../auth/login_screen.dart';
import 'owner_dashboard.dart';

class ManageSubscriptionScreen extends StatefulWidget {
  const ManageSubscriptionScreen({super.key});

  @override
  State<ManageSubscriptionScreen> createState() =>
      _ManageSubscriptionScreenState();
}

class _ManageSubscriptionScreenState extends State<ManageSubscriptionScreen> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color darkBlue = Color(0xFF003DA2);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);
  static const Color danger = Color(0xFFBA1A1A);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool isLoading = false;
  String ownerName = '';
  String stationId = '';
  String stationName = '';
  String currentPlan = 'Premium';

  List<TransactionHistory> transactions = [];

  @override
  void initState() {
    super.initState();
    _loadOwnerData();
    _loadTransactions();
  }

  Future<void> _loadOwnerData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        setState(() {
          ownerName = data['name'] ?? 'Station Owner';
          stationId = data['stationId'] ?? 'N/A';
          stationName = data['stationName'] ?? 'Water Station';
          currentPlan = data['plan'] ?? 'Premium';
        });
      }
    } catch (e) {
      print('Error loading owner data: $e');
    }
  }

  Future<void> _loadTransactions() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final querySnapshot = await _firestore
          .collection('transactions')
          .where('ownerId', isEqualTo: user.uid)
          .orderBy('date', descending: true)
          .limit(10)
          .get();

      setState(() {
        transactions = querySnapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return TransactionHistory(
            transactionId: data['transactionId'] ?? '#N/A',
            date: data['date'] ?? 'N/A',
            description: data['description'] ?? 'N/A',
            amount: '₱${data['amount'] ?? 0}',
            status: data['status'] ?? 'Pending',
          );
        }).toList();
      });
    } catch (e) {
      print('Error loading transactions: $e');
    }
  }

  void logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> requestRenewal() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showMessage('Please login again');
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        String selectedPlan = currentPlan == 'Premium' ? 'Premium' : 'Premium';

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Request Subscription Renewal'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Station: $stationName'),
                  const SizedBox(height: 8),
                  Text('Current Plan: $currentPlan'),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedPlan,
                    decoration: const InputDecoration(
                      labelText: 'Select Plan',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Basic', child: Text('Basic Plan - ₱49/month')),
                      DropdownMenuItem(value: 'Premium', child: Text('Premium Plan - ₱129/month')),
                    ],
                    onChanged: (value) {
                      setDialogState(() {
                        selectedPlan = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your request will be sent to Super Admin for approval.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    setState(() => isLoading = true);

                    try {
                      // Save to subscription_requests collection
                      await _firestore.collection('subscription_requests').add({
                        'clientName': ownerName,
                        'stationName': stationName,
                        'stationCode': stationId,
                        'plan': selectedPlan,
                        'currentPlan': currentPlan,
                        'status': 'pending',
                        'requestType': 'renewal',
                        'createdAt': FieldValue.serverTimestamp(),
                        'ownerId': user.uid,
                        'ownerEmail': user.email,
                      });

                      // Also save as notification for Super Admin
                      await _firestore.collection('notifications').add({
                        'title': 'Subscription Renewal Request',
                        'message': '$stationName is requesting to ${selectedPlan == currentPlan ? 'renew' : 'upgrade to'} $selectedPlan plan',
                        'type': 'subscription',
                        'status': 'unread',
                        'createdAt': FieldValue.serverTimestamp(),
                        'stationId': stationId,
                        'ownerId': user.uid,
                      });

                      if (!mounted) return;
                      showMessage('Renewal request has been submitted to Super Admin.');

                    } catch (e) {
                      if (!mounted) return;
                      showMessage('Error: $e');
                    }

                    setState(() => isLoading = false);
                  },
                  child: const Text('Submit Request'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void viewHistory() {
    showMessage('Transaction history is already displayed below.');
  }

  void contactSuperAdmin() {
    showDialog(
      context: context,
      builder: (context) {
        final messageController = TextEditingController();

        return AlertDialog(
          title: const Text('Contact Super Admin'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Send a message to Super Admin regarding your subscription concern:',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: messageController,
                decoration: const InputDecoration(
                  hintText: 'Type your message here...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final user = FirebaseAuth.instance.currentUser;
                if (user == null) return;

                await _firestore.collection('notifications').add({
                  'title': 'Support Message from Owner',
                  'message': messageController.text.isNotEmpty
                      ? messageController.text
                      : 'Subscription concern from $stationName',
                  'type': 'support',
                  'status': 'unread',
                  'createdAt': FieldValue.serverTimestamp(),
                  'stationName': stationName,
                  'ownerId': user.uid,
                  'ownerName': ownerName,
                });

                Navigator.pop(context);
                showMessage('Support message sent to Super Admin.');
              },
              child: const Text('Send Message'),
            ),
          ],
        );
      },
    );
  }

  void browsePlans() {
    showMessage('Browse Plans feature will be added later.');
  }

  void managePaymentMethods() {
    showMessage('Payment method management will be added later.');
  }

  void loadMoreHistory() {
    showMessage('More transaction history will be loaded soon.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Row(
        children: [
          _sideBar(),
          Expanded(
            child: Column(
              children: [
                _topBar(),
                Expanded(
                  child: isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: _currentPlanCard(),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: _planDetailsCard(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        _transactionHistoryCard(),
                        const SizedBox(height: 28),
                        Row(
                          children: [
                            Expanded(child: _changePlanCard()),
                            const SizedBox(width: 24),
                            Expanded(child: _automaticBillingCard()),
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
        onPressed: contactSuperAdmin,
        child: const Icon(Icons.chat_bubble_outline_rounded),
      ),
    );
  }

  Widget _sideBar() {
    return Container(
      width: 270,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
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
          const SizedBox(height: 42),
          _OwnerNavItem(
            icon: Icons.dashboard_rounded,
            label: 'Dashboard',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OwnerDashboard()),
              );
            },
          ),
          _OwnerNavItem(
            icon: Icons.payments_outlined,
            label: 'Manage Subscription',
            active: true,
            onTap: () {},
          ),
          _OwnerNavItem(
            icon: Icons.bar_chart_rounded,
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
            onTap: logout,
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
          Text(
            'Manage Subscription',
            style: GoogleFonts.manrope(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: textDark,
            ),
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
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                ownerName.isNotEmpty ? ownerName : 'Station Owner',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                ),
              ),
              Text(
                '$currentPlan Member',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: textMuted,
                ),
              ),
            ],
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

  Widget _currentPlanCard() {
    return Container(
      height: 340,
      padding: const EdgeInsets.all(34),
      decoration: _cardDecoration(),
      child: Stack(
        children: [
          Positioned(
            right: -38,
            top: -42,
            child: Icon(
              Icons.verified_rounded,
              size: 150,
              color: primaryBlue.withOpacity(0.05),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9FBEF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Active Plan',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Monthly Billing',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        currentPlan == 'Premium' ? '₱4,999.00' : '₱2,500.00',
                        style: GoogleFonts.manrope(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: textDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '$currentPlan Tier',
                style: GoogleFonts.manrope(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: primaryBlue,
                ),
              ),
              const Spacer(),
              Divider(color: Colors.grey.shade200),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _DateInfo(
                      label: 'Start Date',
                      value: 'Jan 1, 2026',
                      danger: false,
                    ),
                  ),
                  Expanded(
                    child: _DateInfo(
                      label: 'Expiry Date',
                      value: 'Dec 31, 2026',
                      danger: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 34),
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [primaryBlue, cyanBlue],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: primaryBlue.withOpacity(0.20),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: requestRenewal,
                      icon: const Icon(Icons.update_rounded),
                      label: const Text('Request Renewal'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 18,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: GoogleFonts.inter(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  OutlinedButton.icon(
                    onPressed: viewHistory,
                    icon: const Icon(Icons.history_rounded),
                    label: const Text('View History'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: darkBlue,
                      side: const BorderSide(color: darkBlue),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 18,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: GoogleFonts.inter(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _planDetailsCard() {
    return Container(
      height: 340,
      padding: const EdgeInsets.all(34),
      decoration: BoxDecoration(
        color: darkBlue,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: darkBlue.withOpacity(0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Plan Details',
            style: GoogleFonts.manrope(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 26),
          const _PlanDetailItem(text: 'Unlimited Users'),
          const SizedBox(height: 18),
          const _PlanDetailItem(text: 'Delivery Enabled'),
          const SizedBox(height: 18),
          const _PlanDetailItem(text: 'Priority Support'),
          const SizedBox(height: 18),
          const _PlanDetailItem(text: 'Custom Invoicing'),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton.icon(
              onPressed: contactSuperAdmin,
              icon: const Icon(Icons.support_agent_rounded),
              label: const Text('Contact Super Admin'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withOpacity(0.35)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _transactionHistoryCard() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(34),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Transaction History',
                        style: GoogleFonts.manrope(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Record of your recent payments and tier adjustments.',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    showMessage('Filter feature will be added later.');
                  },
                  icon: const Icon(Icons.filter_list_rounded),
                  color: textMuted,
                ),
              ],
            ),
          ),
          Container(
            color: const Color(0xFFFAFCFF),
            padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 16),
            child: Row(
              children: [
                _HeaderText('Transaction ID', flex: 2),
                _HeaderText('Date', flex: 2),
                _HeaderText('Description', flex: 3),
                _HeaderText('Amount', flex: 2, alignRight: true),
                _HeaderText('Status', flex: 1, center: true),
              ],
            ),
          ),
          if (transactions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Text('No transaction history found.'),
            )
          else
            ...transactions.map((item) {
              return _TransactionRow(item: item);
            }),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextButton(
              onPressed: loadMoreHistory,
              child: Text(
                'Load more history',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w800,
                  color: darkBlue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _changePlanCard() {
    return _BottomInfoCard(
      icon: Icons.help_outline_rounded,
      iconBg: const Color(0xFFEAF2FF),
      iconColor: primaryBlue,
      title: 'Need to change your plan?',
      description:
      'Upgrade or downgrade your current subscription level to match your business growth.',
      actionLabel: 'Browse Plans',
      onTap: browsePlans,
    );
  }

  Widget _automaticBillingCard() {
    return _BottomInfoCard(
      icon: Icons.receipt_long_rounded,
      iconBg: const Color(0xFFD9FBFF),
      iconColor: const Color(0xFF006875),
      title: 'Automatic Billing',
      description:
      'Your next charge will be processed on Nov 01, 2026.',
      actionLabel: 'Manage Payment Methods',
      onTap: managePaymentMethods,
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

class TransactionHistory {
  final String transactionId;
  final String date;
  final String description;
  final String amount;
  final String status;

  TransactionHistory({
    required this.transactionId,
    required this.date,
    required this.description,
    required this.amount,
    required this.status,
  });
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

class _DateInfo extends StatelessWidget {
  final String label;
  final String value;
  final bool danger;

  const _DateInfo({
    required this.label,
    required this.value,
    required this.danger,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            letterSpacing: 1.2,
            color: const Color(0xFF5D6B82),
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.manrope(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: danger ? Colors.red : const Color(0xFF191C1E),
          ),
        ),
      ],
    );
  }
}

class _PlanDetailItem extends StatelessWidget {
  final String text;

  const _PlanDetailItem({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_outline_rounded,
          color: Color(0xFF9CECFB),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _HeaderText extends StatelessWidget {
  final String text;
  final int flex;
  final bool alignRight;
  final bool center;

  const _HeaderText(
      this.text, {
        required this.flex,
        this.alignRight = false,
        this.center = false,
      });

  @override
  Widget build(BuildContext context) {
    TextAlign textAlign = TextAlign.left;

    if (center) {
      textAlign = TextAlign.center;
    } else if (alignRight) {
      textAlign = TextAlign.right;
    }

    return Expanded(
      flex: flex,
      child: Text(
        text.toUpperCase(),
        textAlign: textAlign,
        style: GoogleFonts.inter(
          fontSize: 11,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF5D6B82),
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final TransactionHistory item;

  const _TransactionRow({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final bool isPaid = item.status == 'Paid';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 22),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFEAF0F8)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              item.transactionId,
              style: GoogleFonts.inter(
                color: const Color(0xFF334155),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              item.date,
              style: GoogleFonts.inter(
                color: const Color(0xFF191C1E),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              item.description,
              style: GoogleFonts.inter(
                color: const Color(0xFF003DA2),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              item.amount,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF191C1E),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                decoration: BoxDecoration(
                  color: isPaid ? const Color(0xFFE9FBEF) : const Color(0xFFFFE4E8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.status,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isPaid ? Colors.green.shade700 : Colors.red,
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

class _BottomInfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onTap;

  const _BottomInfoCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 190,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFEAF0F8)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0052D4).withOpacity(0.06),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 32,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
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
                const SizedBox(height: 8),
                Text(
                  description,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    height: 1.35,
                    color: const Color(0xFF5D6B82),
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: onTap,
                  child: Row(
                    children: [
                      Text(
                        actionLabel,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: iconColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: iconColor,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
