import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/web_user_session.dart';
import 'delivery_sidebar.dart';

class DeliveryDashboard extends StatefulWidget {
  const DeliveryDashboard({super.key});

  @override
  State<DeliveryDashboard> createState() => _DeliveryDashboardState();
}

class _DeliveryDashboardState extends State<DeliveryDashboard> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  String selectedTab = 'Available';

  String asStr(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  double asNum(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String peso(num value) => '₱${value.toStringAsFixed(2)}';

  String orderNumber(Map<String, dynamic> data, String id) {
    final safeId = id.length >= 6 ? id.substring(0, 6).toUpperCase() : id;
    return asStr(data['orderNumber'], fallback: 'WP-$safeId');
  }

  String productSummary(Map<String, dynamic> data) {
    final items = data['items'];

    if (items is List && items.isNotEmpty) {
      if (items.length == 1) {
        final item = items.first;

        if (item is Map) {
          final name = asStr(item['name'], fallback: 'Water Product');
          final qty = asNum(item['quantity']).toInt();
          return '$name x$qty';
        }
      }

      int qty = 0;

      for (final item in items) {
        if (item is Map) {
          qty += asNum(item['quantity']).toInt();
        }
      }

      return '${items.length} products x$qty';
    }

    final name = asStr(data['productName'], fallback: 'Water Product');
    final qty = asNum(data['quantity']).toInt();

    return '$name x${qty == 0 ? 1 : qty}';
  }

  bool belongsToThisStation(Map<String, dynamic> data) {
    final orderStationId = asStr(data['stationId']);
    final orderStationName = asStr(data['stationName']);

    // Existing orders in your database may not yet have stationId.
    // For prototype testing, empty stationId is treated as the default station.
    if (orderStationId.isEmpty && orderStationName.isEmpty) return true;

    return orderStationId == WebUserSession.stationId ||
        orderStationName.toLowerCase() == WebUserSession.stationName.toLowerCase();
  }

  bool visibleForSelectedTab(Map<String, dynamic> data) {
    if (!belongsToThisStation(data)) return false;

    final status = asStr(data['deliveryStatus'], fallback: 'waiting_verification').toLowerCase();
    final riderId = asStr(data['assignedRiderId']);

    if (selectedTab == 'Available') {
      return status == 'preparing' && riderId.isEmpty;
    }

    if (selectedTab == 'My Delivery') {
      return riderId == WebUserSession.uid &&
          (status == 'preparing' || status == 'out_for_delivery');
    }

    return riderId == WebUserSession.uid && status == 'delivered';
  }

  Future<void> acceptDelivery(String orderId) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'assignedRiderId': WebUserSession.uid,
      'assignedRiderName': WebUserSession.name,
      'stationId': WebUserSession.stationId,
      'stationName': WebUserSession.stationName,
      'deliveryStatus': 'preparing',
      'assignedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    showMessage('Delivery accepted.');
  }

  Future<void> startDelivery(String orderId) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'assignedRiderId': WebUserSession.uid,
      'assignedRiderName': WebUserSession.name,
      'deliveryStatus': 'out_for_delivery',
      'outForDeliveryAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    showMessage('Order is now out for delivery.');
  }

  Future<void> markDelivered(String orderId) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'assignedRiderId': WebUserSession.uid,
      'assignedRiderName': WebUserSession.name,
      'deliveryStatus': 'delivered',
      'deliveredAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    showMessage('Order marked as delivered.');
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Color statusColor(String status) {
    final s = status.toLowerCase();

    if (s == 'delivered') return Colors.green;
    if (s == 'out_for_delivery') return Colors.teal;
    if (s == 'preparing') return Colors.orange;

    return textMuted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Row(
        children: [
          const DeliverySidebar(),
          Expanded(
            child: Column(
              children: [
                topBar(),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance.collection('orders').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text('Unable to load deliveries: ${snapshot.error}'),
                        );
                      }

                      final allDocs = snapshot.data?.docs ?? [];
                      final docs = allDocs.where((doc) => visibleForSelectedTab(doc.data())).toList();

                      final preparingCount = allDocs
                          .where((doc) =>
                              belongsToThisStation(doc.data()) &&
                              asStr(doc.data()['deliveryStatus']) == 'preparing' &&
                              asStr(doc.data()['assignedRiderId']).isEmpty)
                          .length;

                      final activeCount = allDocs
                          .where((doc) =>
                              asStr(doc.data()['assignedRiderId']) == WebUserSession.uid &&
                              asStr(doc.data()['deliveryStatus']) == 'out_for_delivery')
                          .length;

                      final deliveredCount = allDocs
                          .where((doc) =>
                              asStr(doc.data()['assignedRiderId']) == WebUserSession.uid &&
                              asStr(doc.data()['deliveryStatus']) == 'delivered')
                          .length;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            summaryCards(preparingCount, activeCount, deliveredCount),
                            const SizedBox(height: 24),
                            tabBar(),
                            const SizedBox(height: 24),
                            if (docs.isEmpty)
                              emptyState()
                            else
                              Wrap(
                                spacing: 22,
                                runSpacing: 22,
                                children: docs.map((doc) => deliveryCard(doc.id, doc.data())).toList(),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget topBar() {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 30),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Text(
            'Delivery Rider Dashboard',
            style: GoogleFonts.manrope(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: textDark,
            ),
          ),
          const SizedBox(width: 14),
          badge(WebUserSession.stationName, primaryBlue),
          const Spacer(),
          const Icon(Icons.delivery_dining_rounded, color: primaryBlue),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                WebUserSession.name.isEmpty ? 'Delivery Rider' : WebUserSession.name,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: textDark,
                ),
              ),
              Text(
                WebUserSession.email,
                style: GoogleFonts.inter(fontSize: 10, color: textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget summaryCards(int preparing, int active, int delivered) {
    return Row(
      children: [
        Expanded(child: summaryCard('Available Deliveries', preparing.toString(), Icons.assignment_outlined, Colors.orange)),
        const SizedBox(width: 18),
        Expanded(child: summaryCard('Out for Delivery', active.toString(), Icons.local_shipping_outlined, Colors.teal)),
        const SizedBox(width: 18),
        Expanded(child: summaryCard('Completed', delivered.toString(), Icons.check_circle_outline_rounded, Colors.green)),
      ],
    );
  }

  Widget summaryCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: cardDecoration(),
      child: Row(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(18)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.inter(color: textMuted, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(value, style: GoogleFonts.manrope(fontSize: 28, fontWeight: FontWeight.w900, color: textDark)),
            ],
          ),
        ],
      ),
    );
  }

  Widget tabBar() {
    final tabs = ['Available', 'My Delivery', 'Delivered'];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAF0F8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: tabs.map((tab) {
          final active = selectedTab == tab;

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: InkWell(
              onTap: () => setState(() => selectedTab = tab),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: active ? primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  tab,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w900,
                    color: active ? Colors.white : textMuted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget deliveryCard(String orderId, Map<String, dynamic> data) {
    final status = asStr(data['deliveryStatus'], fallback: 'preparing');
    final paymentStatus = asStr(data['paymentStatus'], fallback: 'unpaid');
    final assignedRiderId = asStr(data['assignedRiderId']);
    final customerName = asStr(data['customerName'], fallback: 'Customer');
    final phone = asStr(data['customerPhone'], fallback: 'No phone');
    final address = asStr(data['deliveryAddress'], fallback: 'No address');

    return Container(
      width: 420,
      padding: const EdgeInsets.all(24),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(orderNumber(data, orderId), style: GoogleFonts.manrope(fontSize: 22, fontWeight: FontWeight.w900, color: primaryBlue)),
              const Spacer(),
              badge(status.replaceAll('_', ' '), statusColor(status)),
            ],
          ),
          const SizedBox(height: 18),
          infoRow(Icons.person_outline, 'Customer', customerName),
          infoRow(Icons.phone_outlined, 'Phone', phone),
          infoRow(Icons.location_on_outlined, 'Address', address),
          infoRow(Icons.water_drop_outlined, 'Items', productSummary(data)),
          infoRow(Icons.payments_outlined, 'Total', peso(asNum(data['totalAmount']))),
          infoRow(Icons.verified_outlined, 'Payment', paymentStatus),
          const SizedBox(height: 20),
          if (paymentStatus != 'paid')
            noticeBox('Payment is not yet confirmed. Delivery action is disabled.', Colors.orange)
          else if (assignedRiderId.isEmpty)
            actionButton('Accept Delivery', Icons.task_alt_rounded, () => acceptDelivery(orderId))
          else if (status == 'preparing')
            actionButton('Start Delivery', Icons.local_shipping_outlined, () => startDelivery(orderId))
          else if (status == 'out_for_delivery')
            actionButton('Mark as Delivered', Icons.check_circle_outline_rounded, () => markDelivered(orderId))
          else
            noticeBox('Delivery completed.', Colors.green),
        ],
      ),
    );
  }

  Widget actionButton(String label, IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget noticeBox(String text, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(14)),
      child: Text(text, style: GoogleFonts.inter(color: color, fontWeight: FontWeight.w800)),
    );
  }

  Widget infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryBlue, size: 22),
          const SizedBox(width: 12),
          SizedBox(width: 78, child: Text(label, style: GoogleFonts.inter(color: textMuted, fontWeight: FontWeight.w800, fontSize: 12))),
          Expanded(child: Text(value, style: GoogleFonts.inter(color: textDark, fontWeight: FontWeight.w800))),
        ],
      ),
    );
  }

  Widget badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(18)),
      child: Text(label.toUpperCase(), style: GoogleFonts.inter(color: color, fontWeight: FontWeight.w900, fontSize: 11)),
    );
  }

  Widget emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(34),
      decoration: cardDecoration(),
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined, size: 56, color: textMuted),
          const SizedBox(height: 14),
          Text('No deliveries found.', style: GoogleFonts.manrope(fontSize: 22, fontWeight: FontWeight.w900, color: textDark)),
          const SizedBox(height: 6),
          Text(
            'Orders will appear here after cashier confirms payment and status becomes preparing.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: textMuted),
          ),
        ],
      ),
    );
  }

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: const Color(0xFFEAF0F8)),
      boxShadow: [
        BoxShadow(color: primaryBlue.withOpacity(.06), blurRadius: 22, offset: const Offset(0, 10)),
      ],
    );
  }
}
