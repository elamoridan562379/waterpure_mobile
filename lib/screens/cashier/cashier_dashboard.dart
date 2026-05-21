import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'cashier_sidebar.dart';
import 'cashier_record_sale_screen.dart';

class CashierDashboard extends StatelessWidget {
  const CashierDashboard({super.key});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color darkBlue = Color(0xFF003DA2);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  double asNum(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String asStr(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String peso(num value) => '₱${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const CashierRecordSaleScreen()),
          );
        },
        child: const Icon(Icons.add_rounded),
      ),
      body: Row(
        children: [
          const CashierSidebar(activeIndex: 0),
          Expanded(
            child: Column(
              children: [
                topBar(),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance.collection('orders').snapshots(),
                    builder: (context, snapshot) {
                      final orders = snapshot.data?.docs ?? [];
                      final paidOrders = orders.where((d) => asStr(d.data()['paymentStatus']) == 'paid').toList();
                      final pending = orders.where((d) {
                        final s = asStr(d.data()['paymentStatus'], fallback: 'unpaid');
                        return s == 'unpaid' || s == 'pending' || s == 'pending_verification';
                      }).length;
                      final salesToday = paidOrders.fold<double>(0, (sum, d) => sum + asNum(d.data()['totalAmount']));
                      final receipts = paidOrders.where((d) => d.data()['receiptGenerated'] == true).length;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            welcomeSection(),
                            const SizedBox(height: 26),
                            Row(
                              children: [
                                Expanded(child: summaryCard('Sales Today', peso(salesToday), 'From paid Firestore orders', Icons.payments_outlined, primaryBlue)),
                                const SizedBox(width: 24),
                                Expanded(child: summaryCard('Pending Payments', pending.toString(), 'Requires action', Icons.hourglass_empty_rounded, Colors.orange)),
                                const SizedBox(width: 24),
                                Expanded(child: summaryCard('Total Orders', orders.length.toString(), 'Customer + walk-in', Icons.shopping_cart_outlined, textDark)),
                                const SizedBox(width: 24),
                                Expanded(child: summaryCard('Receipts Generated', receipts.toString(), 'Paid orders with receipt', Icons.receipt_long_outlined, textDark)),
                              ],
                            ),
                            const SizedBox(height: 30),
                            activityCard(orders),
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
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 30),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Text('Cashier Dashboard', style: GoogleFonts.manrope(fontSize: 24, fontWeight: FontWeight.w900, color: textDark)),
          const SizedBox(width: 14),
          badge('LIVE', const Color(0xFF006875)),
          const Spacer(),
          Text('Cashier Dashboard', style: GoogleFonts.inter(fontSize: 13, color: textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(width: 20),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded), color: textMuted),
          IconButton(onPressed: () {}, icon: const Icon(Icons.account_circle_outlined), color: textMuted),
        ],
      ),
    );
  }

  Widget welcomeSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome, Cashier', style: GoogleFonts.manrope(fontSize: 34, fontWeight: FontWeight.w900, color: darkBlue)),
              const SizedBox(height: 4),
              Text("Here's a summary of the station's Firestore activity today.", style: GoogleFonts.inter(fontSize: 15, color: textDark)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFD8E1EF))),
          child: Row(
            children: [
              const Icon(Icons.cloud_done_outlined, size: 16, color: primaryBlue),
              const SizedBox(width: 8),
              Text('Firestore Connected', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: textDark)),
            ],
          ),
        ),
      ],
    );
  }

  Widget summaryCard(String title, String value, String note, IconData icon, Color accent) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: cardDecoration(),
      child: Stack(
        children: [
          Positioned(right: -10, bottom: -18, child: Icon(icon, size: 76, color: accent.withOpacity(.07))),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title.toUpperCase(), style: GoogleFonts.inter(fontSize: 11, letterSpacing: 1.2, color: textMuted, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              Text(value, style: GoogleFonts.manrope(fontSize: 28, fontWeight: FontWeight.w900, color: accent)),
              const SizedBox(height: 6),
              Text(note, style: GoogleFonts.inter(fontSize: 12, color: textMuted, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget activityCard(List<QueryDocumentSnapshot<Map<String, dynamic>>> orders) {
    final latest = [...orders];
    latest.sort((a, b) {
      final aTime = a.data()['createdAt'];
      final bTime = b.data()['createdAt'];
      final aMs = aTime is Timestamp ? aTime.millisecondsSinceEpoch : 0;
      final bMs = bTime is Timestamp ? bTime.millisecondsSinceEpoch : 0;
      return bMs.compareTo(aMs);
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent Activity', style: GoogleFonts.manrope(fontSize: 22, fontWeight: FontWeight.w900, color: textDark)),
          const SizedBox(height: 4),
          Text('Live transaction stream from Firestore', style: GoogleFonts.inter(color: textMuted)),
          const SizedBox(height: 18),
          if (latest.isEmpty)
            Text('No orders yet. Customer mobile orders will appear here.', style: GoogleFonts.inter(color: textMuted))
          else
            ...latest.take(5).map((doc) {
              final data = doc.data();
              final orderNumber = asStr(data['orderNumber'], fallback: '#${doc.id.substring(0, 6).toUpperCase()}');
              final customer = asStr(data['customerName'], fallback: 'Customer');
              final status = asStr(data['paymentStatus'], fallback: 'unpaid');
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade100))),
                child: Row(
                  children: [
                    CircleAvatar(backgroundColor: const Color(0xFFEAF2FF), child: Text(orderNumber.replaceAll('#', '').substring(0, 2), style: GoogleFonts.inter(color: primaryBlue, fontWeight: FontWeight.w900))),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$orderNumber - $customer', style: GoogleFonts.inter(fontWeight: FontWeight.w900, color: textDark)),
                          Text('Payment: ${status.replaceAll('_', ' ')}', style: GoogleFonts.inter(fontSize: 12, color: textMuted)),
                        ],
                      ),
                    ),
                    Text(peso(asNum(data['totalAmount'])), style: GoogleFonts.inter(fontWeight: FontWeight.w900, color: textDark)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(18)),
      child: Text(text, style: GoogleFonts.inter(fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900, color: color)),
    );
  }

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFEAF0F8)),
      boxShadow: [BoxShadow(color: primaryBlue.withOpacity(.05), blurRadius: 18, offset: const Offset(0, 8))],
    );
  }
}
