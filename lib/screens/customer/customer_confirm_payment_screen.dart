import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'customer_dashboard.dart';
import 'customer_place_order_screen.dart';
import 'customer_profile_screen.dart';
import 'customer_track_delivery_screen.dart';

class CustomerConfirmPaymentScreen extends StatefulWidget {
  const CustomerConfirmPaymentScreen({super.key});

  @override
  State<CustomerConfirmPaymentScreen> createState() =>
      _CustomerConfirmPaymentScreenState();
}

class _CustomerConfirmPaymentScreenState
    extends State<CustomerConfirmPaymentScreen> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color darkBlue = Color(0xFF003DA2);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  final TextEditingController referenceController = TextEditingController();

  String selectedPayment = 'Cash on Delivery';
  bool proofUploaded = false;
  bool isSubmitting = false;

  @override
  void dispose() {
    referenceController.dispose();
    super.dispose();
  }

  String? get currentUid => FirebaseAuth.instance.currentUser?.uid;

  Stream<QuerySnapshot<Map<String, dynamic>>> _ordersStream() {
    final uid = currentUid;
    if (uid == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('orders')
        .where('customerId', isEqualTo: uid)
        .snapshots();
  }

  QueryDocumentSnapshot<Map<String, dynamic>>? _latestOrder(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    if (docs.isEmpty) return null;

    docs.sort((a, b) {
      final aTime = a.data()['createdAt'];
      final bTime = b.data()['createdAt'];

      final aMillis = aTime is Timestamp ? aTime.millisecondsSinceEpoch : 0;
      final bMillis = bTime is Timestamp ? bTime.millisecondsSinceEpoch : 0;

      return bMillis.compareTo(aMillis);
    });

    return docs.first;
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String _asString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String _peso(double value) {
    return '₱${value.toStringAsFixed(2)}';
  }

  String _paymentStatusLabel(String status) {
    final value = status.toLowerCase();

    if (value == 'paid') return 'Paid';
    if (value == 'pending_verification') return 'Pending';
    if (value == 'rejected') return 'Rejected';
    return 'Unpaid';
  }

  Color _paymentStatusColor(String status) {
    final value = status.toLowerCase();

    if (value == 'paid') return Colors.green;
    if (value == 'pending_verification') return Colors.orange;
    if (value == 'rejected') return Colors.red;
    return Colors.red;
  }

  List<Map<String, dynamic>> _orderItems(Map<String, dynamic> order) {
    final rawItems = order['items'];

    if (rawItems is List && rawItems.isNotEmpty) {
      return rawItems.map((item) {
        if (item is Map<String, dynamic>) {
          return item;
        }
        if (item is Map) {
          return item.map(
                (key, value) => MapEntry(key.toString(), value),
          );
        }
        return <String, dynamic>{};
      }).toList();
    }

    return [
      {
        'name': order['productName'] ?? 'Water Product',
        'quantity': order['quantity'] ?? 1,
        'price': order['price'] ?? order['unitPrice'] ?? 0,
        'size': order['size'] ?? '',
      }
    ];
  }

  Future<void> confirmPayment(
      QueryDocumentSnapshot<Map<String, dynamic>> orderDoc,
      ) async {
    final order = orderDoc.data();
    final paymentStatus = _asString(order['paymentStatus']).toLowerCase();

    if (paymentStatus == 'pending_verification') {
      showMessage('Payment is already pending verification.');
      return;
    }

    if (paymentStatus == 'paid') {
      showMessage('This order is already paid.');
      return;
    }

    if (selectedPayment != 'Cash on Delivery' &&
        referenceController.text.trim().isEmpty) {
      showMessage('Please enter transaction reference number.');
      return;
    }

    if (selectedPayment != 'Cash on Delivery' && !proofUploaded) {
      showMessage('Please upload proof of payment.');
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final totalAmount = _asDouble(order['totalAmount']);
      final orderNumber = _asString(order['orderNumber'],
          fallback: '#${orderDoc.id.substring(0, 6).toUpperCase()}');

      await FirebaseFirestore.instance.collection('payments').add({
        'orderId': orderDoc.id,
        'orderNumber': orderNumber,
        'customerId': currentUid,
        'customerName': _asString(order['customerName'], fallback: 'Customer'),
        'amount': totalAmount,
        'paymentMethod': selectedPayment,
        'referenceNumber': referenceController.text.trim(),
        'status': 'pending_verification',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderDoc.id)
          .update({
        'paymentMethod': selectedPayment,
        'paymentReference': referenceController.text.trim(),
        'paymentStatus': 'pending_verification',
        'deliveryStatus': 'waiting_verification',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            icon: const Icon(
              Icons.check_circle_rounded,
              color: Colors.green,
              size: 52,
            ),
            title: Text(
              'Payment Submitted!',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w900,
              ),
            ),
            content: Text(
              'Your payment is now pending verification.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: textMuted,
              ),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CustomerTrackDeliveryScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Done'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      showMessage('Failed to submit payment. Please try again.');
    }

    if (mounted) {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void goHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CustomerDashboard()),
    );
  }

  void goOrder() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CustomerPlaceOrderScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      bottomNavigationBar: _bottomNavigation(),
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _ordersStream(),
                builder: (context, snapshot) {
                  if (currentUid == null) {
                    return _emptyState('Please login first.');
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return _emptyState('Unable to load order details.');
                  }

                  final docs = snapshot.data?.docs ?? [];
                  final latestOrder = _latestOrder(docs);

                  if (latestOrder == null) {
                    return _emptyState(
                      'No order found. Please place an order first.',
                    );
                  }

                  return _content(latestOrder);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(QueryDocumentSnapshot<Map<String, dynamic>> orderDoc) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _pageHeader(orderDoc.data()),
          const SizedBox(height: 24),
          _orderSummaryCard(orderDoc.data(), orderDoc.id),
          const SizedBox(height: 28),
          _paymentMethodSection(),
          const SizedBox(height: 28),
          _verificationSection(),
          const SizedBox(height: 32),
          _confirmButton(orderDoc),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'By clicking confirm, you agree to our terms of service\nregarding payment processing.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12,
                height: 1.5,
                color: textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 15,
            color: textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 20),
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
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Customer Dashboard',
              style: GoogleFonts.manrope(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: primaryBlue,
              ),
            ),
          ),
          IconButton(
            onPressed: () => showMessage('No new notifications.'),
            icon: const Icon(Icons.notifications_none_rounded),
            color: primaryBlue,
          ),
        ],
      ),
    );
  }

  Widget _pageHeader(Map<String, dynamic> order) {
    final paymentStatus = _asString(order['paymentStatus'], fallback: 'unpaid');
    final label = _paymentStatusLabel(paymentStatus);
    final color = _paymentStatusColor(paymentStatus);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TRANSACTION DETAIL',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  letterSpacing: 1.6,
                  color: textMuted,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Confirm\nPayment',
                style: GoogleFonts.manrope(
                  fontSize: 26,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  color: textDark,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.13),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                label == 'Pending' ? 'Pending\nVerification' : label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  letterSpacing: 1.2,
                  height: 1.2,
                  color: color,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _orderSummaryCard(Map<String, dynamic> order, String docId) {
    final orderNumber = _asString(
      order['orderNumber'],
      fallback: '#${docId.substring(0, 6).toUpperCase()}',
    );
    final paymentStatus = _asString(order['paymentStatus'], fallback: 'unpaid');
    final statusLabel = _paymentStatusLabel(paymentStatus);
    final statusColor = _paymentStatusColor(paymentStatus);
    final items = _orderItems(order);
    final totalAmount = _asDouble(order['totalAmount']);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: _cardDecoration(),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -38,
            child: Icon(
              Icons.local_drink_outlined,
              size: 130,
              color: primaryBlue.withOpacity(0.04),
            ),
          ),
          Column(
            children: [
              Row(
                children: [
                  _InfoText(
                    label: 'ORDER NUMBER',
                    value: orderNumber,
                    valueColor: primaryBlue,
                  ),
                  const Spacer(),
                  _InfoText(
                    label: 'STATUS',
                    value: statusLabel,
                    alignRight: true,
                    labelColor: statusColor,
                    valueColor: statusColor,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Divider(
                color: Colors.grey.shade200,
                height: 1,
              ),
              const SizedBox(height: 22),
              ...items.map((item) {
                final name = _asString(item['name'], fallback: 'Water Product');
                final qty = _asDouble(item['quantity']).toInt();
                final price = _asDouble(item['price']);
                final itemTotal = qty * price;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      Container(
                        height: 54,
                        width: 54,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF2FF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.water_drop_outlined,
                          color: primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: GoogleFonts.manrope(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: textDark,
                              ),
                            ),
                            Text(
                              '$qty units × ${_peso(price)}',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _peso(itemTotal),
                        style: GoogleFonts.manrope(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: textDark,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Text(
                      'Total Amount',
                      style: GoogleFonts.manrope(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: darkBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _peso(totalAmount),
                            style: GoogleFonts.manrope(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: primaryBlue,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentMethodSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Method',
          style: GoogleFonts.manrope(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: textDark,
          ),
        ),
        const SizedBox(height: 14),
        _PaymentMethodCard(
          icon: Icons.payments_outlined,
          title: 'Cash on Delivery',
          subtitle: 'Pay when water is delivered',
          selected: selectedPayment == 'Cash on Delivery',
          onTap: () {
            setState(() {
              selectedPayment = 'Cash on Delivery';
              proofUploaded = false;
              referenceController.clear();
            });
          },
        ),
        const SizedBox(height: 12),
        _PaymentMethodCard(
          icon: Icons.account_balance_wallet_outlined,
          title: 'GCash',
          subtitle: 'Pay using your GCash wallet',
          selected: selectedPayment == 'GCash',
          onTap: () {
            setState(() => selectedPayment = 'GCash');
          },
        ),
        const SizedBox(height: 12),
        _PaymentMethodCard(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Maya',
          subtitle: 'Pay using your Maya wallet',
          selected: selectedPayment == 'Maya',
          onTap: () {
            setState(() => selectedPayment = 'Maya');
          },
        ),
      ],
    );
  }

  Widget _verificationSection() {
    final bool needsProof = selectedPayment != 'Cash on Delivery';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Verification',
          style: GoogleFonts.manrope(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: textDark,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldLabel('Reference Number'),
              const SizedBox(height: 9),
              TextField(
                controller: referenceController,
                enabled: needsProof,
                decoration: InputDecoration(
                  hintText: needsProof
                      ? 'Enter transaction reference'
                      : 'Not required for Cash on Delivery',
                  filled: true,
                  fillColor: const Color(0xFFF7F9FB),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 18,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFC3C6D7)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFC3C6D7)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: primaryBlue,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _fieldLabel('Proof of Payment'),
              const SizedBox(height: 9),
              InkWell(
                onTap: needsProof
                    ? () {
                  setState(() => proofUploaded = true);
                  showMessage('Receipt photo selected.');
                }
                    : () {
                  showMessage('Proof is not required for COD.');
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: 170,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: needsProof
                        ? const Color(0xFFEAF2FF).withOpacity(0.32)
                        : const Color(0xFFF2F4F6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: needsProof
                          ? const Color(0xFFB3C5FF)
                          : Colors.grey.shade300,
                      width: 1.4,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        proofUploaded
                            ? Icons.check_circle_rounded
                            : Icons.cloud_upload_outlined,
                        color: proofUploaded ? Colors.green : primaryBlue,
                        size: 38,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        proofUploaded
                            ? 'Receipt Photo Uploaded'
                            : 'Upload Receipt Photo',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          color: proofUploaded ? Colors.green : primaryBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        needsProof
                            ? 'JPEG, PNG up to 5MB'
                            : 'Not required for Cash on Delivery',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _confirmButton(
      QueryDocumentSnapshot<Map<String, dynamic>> orderDoc,
      ) {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primaryBlue, cyanBlue],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isSubmitting ? null : () => confirmPayment(orderDoc),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: isSubmitting
            ? const SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: Colors.white,
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Confirm Payment',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_rounded),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.inter(
        fontSize: 12,
        letterSpacing: 1.3,
        color: textMuted,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  Widget _bottomNavigation() {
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
            active: false,
            onTap: goHome,
          ),
          _BottomNavItem(
            icon: Icons.local_drink_outlined,
            label: 'Order',
            active: false,
            onTap: goOrder,
          ),
          _BottomNavItem(
            icon: Icons.payments_outlined,
            label: 'Payment',
            active: true,
            onTap: () {},
          ),
          _BottomNavItem(
            icon: Icons.local_shipping_outlined,
            label: 'Track',
            active: false,
            onTap: () {
              Navigator.pushReplacement(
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
              Navigator.pushReplacement(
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

class _InfoText extends StatelessWidget {
  final String label;
  final String value;
  final bool alignRight;
  final Color? labelColor;
  final Color? valueColor;

  const _InfoText({
    required this.label,
    required this.value,
    this.alignRight = false,
    this.labelColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            letterSpacing: 1.4,
            color: labelColor ?? const Color(0xFF5D6B82),
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.manrope(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: valueColor ?? const Color(0xFF191C1E),
          ),
        ),
      ],
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentMethodCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFEAF2FF).withOpacity(0.45)
              : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? primaryBlue : const Color(0xFFEAF0F8),
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: primaryBlue.withOpacity(0.04),
              blurRadius: 14,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: const BoxDecoration(
                color: Color(0xFFF2F6FB),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: primaryBlue,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.manrope(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 26,
              width: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? primaryBlue : textMuted,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                child: Container(
                  height: 12,
                  width: 12,
                  decoration: const BoxDecoration(
                    color: primaryBlue,
                    shape: BoxShape.circle,
                  ),
                ),
              )
                  : null,
            ),
          ],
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
              size: 26,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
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
