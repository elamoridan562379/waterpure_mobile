import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'customer_confirm_payment_screen.dart';
import 'customer_dashboard.dart';
import 'customer_place_order_screen.dart';
import 'customer_profile_screen.dart';

class CustomerTrackDeliveryScreen extends StatefulWidget {
  const CustomerTrackDeliveryScreen({super.key});

  @override
  State<CustomerTrackDeliveryScreen> createState() =>
      _CustomerTrackDeliveryScreenState();
}

class _CustomerTrackDeliveryScreenState
    extends State<CustomerTrackDeliveryScreen> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color darkBlue = Color(0xFF003DA2);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  bool isUpdating = false;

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

  String _asString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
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
      }
    ];
  }

  String _summaryItems(Map<String, dynamic> order) {
    final items = _orderItems(order);

    if (items.length == 1) {
      final item = items.first;
      final name = _asString(item['name'], fallback: 'Water Product');
      final qty = _asDouble(item['quantity']).toInt();
      return '$name, $qty units';
    }

    final totalQty = items.fold<int>(
      0,
          (sum, item) => sum + _asDouble(item['quantity']).toInt(),
    );

    return '${items.length} products, $totalQty units';
  }

  String _statusLabel(String paymentStatus, String deliveryStatus) {
    final payment = paymentStatus.toLowerCase();
    final delivery = deliveryStatus.toLowerCase();

    if (delivery == 'delivered') return 'DELIVERED';
    if (delivery == 'out_for_delivery') return 'OUT FOR\nDELIVERY';
    if (payment == 'pending_verification' ||
        delivery == 'waiting_verification') {
      return 'WAITING\nVERIFICATION';
    }
    if (payment == 'paid' && delivery == 'preparing') return 'PREPARING';
    if (payment == 'paid') return 'CONFIRMED';
    return 'WAITING\nPAYMENT';
  }

  Color _statusColor(String paymentStatus, String deliveryStatus) {
    final payment = paymentStatus.toLowerCase();
    final delivery = deliveryStatus.toLowerCase();

    if (delivery == 'delivered') return Colors.green;
    if (delivery == 'out_for_delivery') return const Color(0xFF006875);
    if (payment == 'pending_verification' ||
        delivery == 'waiting_verification') {
      return Colors.orange.shade800;
    }
    if (payment == 'paid') return primaryBlue;
    return Colors.red.shade700;
  }

  Future<void> confirmArrival(String orderId) async {
    setState(() {
      isUpdating = true;
    });

    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
        'deliveryStatus': 'delivered',
        'completedAt': FieldValue.serverTimestamp(),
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
              'Arrival Confirmed!',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w900,
              ),
            ),
            content: Text(
              'Your order has been marked as delivered.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: textMuted,
              ),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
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
      showMessage('Unable to confirm arrival. Please try again.');
    }

    if (mounted) {
      setState(() {
        isUpdating = false;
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

  void goPayment() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CustomerConfirmPaymentScreen()),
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
                    return _emptyState('Unable to load tracking details.');
                  }

                  final docs = snapshot.data?.docs ?? [];
                  final latestOrder = _latestOrder(docs);

                  if (latestOrder == null) {
                    return _emptyState(
                      'No order to track. Please place an order first.',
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
    final order = orderDoc.data();
    final paymentStatus = _asString(order['paymentStatus'], fallback: 'unpaid');
    final deliveryStatus =
    _asString(order['deliveryStatus'], fallback: 'waiting_payment');

    final isOutForDelivery =
        deliveryStatus.toLowerCase() == 'out_for_delivery';
    final isDelivered = deliveryStatus.toLowerCase() == 'delivered';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
      child: Column(
        children: [
          _mapOrStatusCard(paymentStatus, deliveryStatus),
          const SizedBox(height: 20),
          _orderInfoCard(order, orderDoc.id),
          const SizedBox(height: 20),
          if (isOutForDelivery || isDelivered) ...[
            _riderInfoCard(),
            const SizedBox(height: 20),
          ],
          _deliveryProgressCard(order),
          const SizedBox(height: 20),
          _actionButtons(orderDoc.id, isOutForDelivery, isDelivered),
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

  Widget _mapOrStatusCard(String paymentStatus, String deliveryStatus) {
    final delivery = deliveryStatus.toLowerCase();
    final payment = paymentStatus.toLowerCase();

    if (delivery == 'out_for_delivery') {
      return _mapCard();
    }

    IconData icon = Icons.hourglass_top_rounded;
    String title = 'Waiting for Payment';
    String message = 'Please submit your payment to continue the order process.';
    Color color = Colors.red.shade700;

    if (payment == 'pending_verification' ||
        delivery == 'waiting_verification') {
      icon = Icons.verified_user_outlined;
      title = 'Waiting for Verification';
      message =
      'Your payment was submitted and is now waiting for cashier verification.';
      color = Colors.orange.shade800;
    } else if (payment == 'paid' && delivery == 'preparing') {
      icon = Icons.local_drink_outlined;
      title = 'Preparing Order';
      message = 'Your payment has been verified. Your water is being prepared.';
      color = primaryBlue;
    } else if (delivery == 'delivered') {
      icon = Icons.check_circle_outline_rounded;
      title = 'Delivered';
      message = 'Your order has been delivered successfully.';
      color = Colors.green;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: color.withOpacity(0.20)),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.06),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 58,
            color: color,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.manrope(
              fontSize: 22,
              color: textDark,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 1.45,
              color: textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapCard() {
    return Container(
      height: 290,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF006875),
            Color(0xFF75D5E8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.15),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.34,
              child: CustomPaint(
                painter: _DeliveryMapPainter(),
              ),
            ),
          ),
          Positioned(
            left: 22,
            top: 22,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.88),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Row(
                children: [
                  Container(
                    height: 8,
                    width: 8,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'RIDER IS NEARBY',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      letterSpacing: 1.7,
                      color: primaryBlue,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            left: 145,
            top: 150,
            child: _MapPin(),
          ),
          const Positioned(
            right: 98,
            bottom: 78,
            child: _MapPin(),
          ),
          Positioned(
            left: 70,
            bottom: 95,
            child: Container(
              height: 34,
              width: 34,
              decoration: BoxDecoration(
                color: primaryBlue,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const Icon(
                Icons.local_shipping_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderInfoCard(Map<String, dynamic> order, String docId) {
    final orderNumber = _asString(
      order['orderNumber'],
      fallback: '#${docId.substring(0, 6).toUpperCase()}',
    );
    final paymentStatus = _asString(order['paymentStatus'], fallback: 'unpaid');
    final deliveryStatus =
    _asString(order['deliveryStatus'], fallback: 'waiting_payment');
    final label = _statusLabel(paymentStatus, deliveryStatus);
    final color = _statusColor(paymentStatus, deliveryStatus);
    final address = _asString(
      order['deliveryAddress'],
      fallback: _asString(order['address'], fallback: 'No address provided'),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Stack(
        children: [
          Positioned(
            right: -34,
            top: -42,
            child: Icon(
              Icons.local_drink_outlined,
              size: 135,
              color: primaryBlue.withOpacity(0.04),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Order $orderNumber',
                      style: GoogleFonts.manrope(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: primaryBlue,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 1.2,
                        letterSpacing: 1.1,
                        color: color,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _summaryItems(order),
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: primaryBlue,
                    size: 30,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DELIVERY ADDRESS',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            letterSpacing: 1.6,
                            color: textMuted,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          address,
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            color: textDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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

  Widget _riderInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 31,
            backgroundColor: primaryBlue,
            child: Text(
              'JD',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Juan Dela Cruz',
                  style: GoogleFonts.manrope(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 17,
                      color: primaryBlue,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'ETA: 15 mins',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: primaryBlue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _CircleButton(
            icon: Icons.call_rounded,
            filled: true,
            onTap: () => showMessage('Calling rider...'),
          ),
          const SizedBox(width: 10),
          _CircleButton(
            icon: Icons.chat_bubble_outline_rounded,
            filled: false,
            onTap: () => showMessage('Opening rider chat...'),
          ),
        ],
      ),
    );
  }

  Widget _deliveryProgressCard(Map<String, dynamic> order) {
    final paymentStatus = _asString(order['paymentStatus'], fallback: 'unpaid');
    final deliveryStatus =
    _asString(order['deliveryStatus'], fallback: 'waiting_payment');

    final payment = paymentStatus.toLowerCase();
    final delivery = deliveryStatus.toLowerCase();

    final waitingVerification =
        payment == 'pending_verification' || delivery == 'waiting_verification';
    final paid = payment == 'paid';
    final preparing = delivery == 'preparing';
    final outForDelivery = delivery == 'out_for_delivery';
    final delivered = delivery == 'delivered';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delivery Progress',
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 28),
          _TimelineItem(
            title: 'Order Placed',
            subtitle: 'Your order has been received',
            completed: true,
            active: payment == 'unpaid' || payment.isEmpty,
            first: true,
          ),
          _TimelineItem(
            title: 'Payment Verification',
            subtitle: waitingVerification
                ? 'Waiting for cashier verification'
                : paid || preparing || outForDelivery || delivered
                ? 'Payment verified'
                : 'Submit payment to continue',
            completed: paid || preparing || outForDelivery || delivered,
            active: waitingVerification,
            icon: Icons.verified_user_outlined,
          ),
          _TimelineItem(
            title: 'Preparing',
            subtitle: preparing || outForDelivery || delivered
                ? 'Water jugs are being filled'
                : 'Will start after payment is verified',
            completed: outForDelivery || delivered,
            active: paid || preparing,
            icon: Icons.local_drink_outlined,
          ),
          _TimelineItem(
            title: 'Out for Delivery',
            subtitle: outForDelivery || delivered
                ? 'Rider is on the way to you'
                : 'Waiting for dispatch',
            completed: delivered,
            active: outForDelivery,
            icon: Icons.local_shipping_rounded,
          ),
          _TimelineItem(
            title: 'Delivered',
            subtitle: delivered
                ? 'Arrival confirmed by customer'
                : 'Expected after rider delivery',
            completed: delivered,
            active: delivered,
            last: true,
            icon: delivered ? Icons.check_rounded : null,
          ),
        ],
      ),
    );
  }

  Widget _actionButtons(
      String orderId,
      bool isOutForDelivery,
      bool isDelivered,
      ) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 58,
            child: OutlinedButton(
              onPressed: () {
                showMessage('Support request opened.');
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: darkBlue,
                side: const BorderSide(color: primaryBlue),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              child: const Text('Need Help?'),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 58,
            child: ElevatedButton(
              onPressed: isOutForDelivery && !isDelivered && !isUpdating
                  ? () => confirmArrival(orderId)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                disabledBackgroundColor: Colors.grey.shade300,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.grey.shade600,
                elevation: isOutForDelivery ? 8 : 0,
                shadowColor: primaryBlue.withOpacity(0.30),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              child: isUpdating
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
                  : Text(
                isDelivered
                    ? 'Delivered'
                    : isOutForDelivery
                    ? 'Confirm Arrival'
                    : 'Not Yet Available',
              ),
            ),
          ),
        ),
      ],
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
            active: false,
            onTap: goPayment,
          ),
          _BottomNavItem(
            icon: Icons.local_shipping_outlined,
            label: 'Track',
            active: true,
            onTap: () {},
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

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  const _CircleButton({
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  static const Color primaryBlue = Color(0xFF0052D4);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      child: Container(
        height: 52,
        width: 52,
        decoration: BoxDecoration(
          color: filled ? primaryBlue : const Color(0xFFEAF2FF),
          shape: BoxShape.circle,
          boxShadow: filled
              ? [
            BoxShadow(
              color: primaryBlue.withOpacity(0.25),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ]
              : [],
        ),
        child: Icon(
          icon,
          color: filled ? Colors.white : primaryBlue,
        ),
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool completed;
  final bool active;
  final bool first;
  final bool last;
  final IconData? icon;

  const _TimelineItem({
    required this.title,
    required this.subtitle,
    required this.completed,
    required this.active,
    this.first = false,
    this.last = false,
    this.icon,
  });

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  @override
  Widget build(BuildContext context) {
    final Color mainColor =
    active ? primaryBlue : completed ? textDark : const Color(0xFFA8B1C2);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 42,
            child: Column(
              children: [
                if (!first)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: const Color(0xFFD8E6FF),
                    ),
                  )
                else
                  const SizedBox(height: 8),
                Container(
                  height: active ? 32 : 14,
                  width: active ? 32 : 14,
                  decoration: BoxDecoration(
                    color: active
                        ? primaryBlue
                        : completed
                        ? primaryBlue
                        : const Color(0xFFE0E3E5),
                    shape: BoxShape.circle,
                    boxShadow: active
                        ? [
                      BoxShadow(
                        color: primaryBlue.withOpacity(0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ]
                        : [],
                  ),
                  child: active
                      ? Icon(
                    icon ?? Icons.check_rounded,
                    color: Colors.white,
                    size: 17,
                  )
                      : null,
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: const Color(0xFFD8E6FF),
                    ),
                  )
                else
                  const SizedBox(height: 50),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: active ? 4 : 0,
                bottom: last ? 0 : 34,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.manrope(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: mainColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            color: active ? primaryBlue : textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (completed && !active)
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      color: Colors.green,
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

class _MapPin extends StatelessWidget {
  const _MapPin();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      width: 26,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        shape: BoxShape.circle,
        border: Border.all(color: Color(0xFF0052D4), width: 3),
      ),
      child: const Icon(
        Icons.location_on_rounded,
        color: Color(0xFF0052D4),
        size: 15,
      ),
    );
  }
}

class _DeliveryMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white.withOpacity(0.75)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final routePaint = Paint()
      ..color = const Color(0xFF0052D4).withOpacity(0.95)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final roadPath = Path()
      ..moveTo(35, 80)
      ..quadraticBezierTo(size.width * 0.40, 35, size.width - 55, 78)
      ..moveTo(45, 210)
      ..quadraticBezierTo(size.width * 0.50, 150, size.width - 35, 190)
      ..moveTo(95, 35)
      ..lineTo(185, size.height - 35)
      ..moveTo(size.width - 90, 40)
      ..lineTo(size.width - 165, size.height - 50)
      ..moveTo(70, 140)
      ..lineTo(size.width - 80, 120);

    final routePath = Path()
      ..moveTo(80, 190)
      ..quadraticBezierTo(size.width * 0.45, 135, size.width - 105, 115);

    canvas.drawPath(roadPath, roadPaint);
    canvas.drawPath(routePath, routePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
