import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'cashier_sidebar.dart';

class CashierMonitorStocksScreen extends StatelessWidget {
  const CashierMonitorStocksScreen({super.key});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);
  static const Color danger = Color(0xFFBA1A1A);

  String asStr(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  int asInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  List<Map<String, dynamic>> fallbackProducts() => [
        {'name': 'Purified Water', 'containerSize': '5 Gallon Slim', 'quantity': 412, 'status': 'High'},
        {'name': 'Mineral Water', 'containerSize': '5 Gallon Round', 'quantity': 24, 'status': 'Low'},
        {'name': 'Distilled Water', 'containerSize': '1 Gallon', 'quantity': 156, 'status': 'Medium'},
        {'name': 'Dispenser Pump Manual', 'containerSize': 'Standard Unit', 'quantity': 8, 'status': 'Low'},
        {'name': 'Sealing Caps', 'containerSize': 'Pack of 100', 'quantity': 242, 'status': 'High'},
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Row(
        children: [
          const CashierSidebar(activeIndex: 1),
          Expanded(
            child: Column(
              children: [
                topBar(),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance.collection('products').snapshots(),
                    builder: (context, snapshot) {
                      final products = snapshot.hasData && snapshot.data!.docs.isNotEmpty
                          ? snapshot.data!.docs.map((d) => d.data()).toList()
                          : fallbackProducts();
                      final total = products.length;
                      final available = products.fold<int>(0, (sum, p) => sum + asInt(p['quantity'] ?? p['stock']));
                      final low = products.where((p) => asStr(p['status']).toLowerCase() == 'low' || asInt(p['quantity'] ?? p['stock']) <= 25).length;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          pageHeader(),
                          const SizedBox(height: 22),
                          if (low > 0) alertBanner(low),
                          const SizedBox(height: 18),
                          Row(children: [
                            Expanded(child: stockSummaryCard('Total Products', '$total', Icons.inventory_2_outlined, primaryBlue)),
                            const SizedBox(width: 14),
                            Expanded(child: stockSummaryCard('Available Stock', '$available', Icons.water_drop_outlined, const Color(0xFF006875))),
                            const SizedBox(width: 14),
                            Expanded(child: stockSummaryCard('Low Stock Items', '$low', Icons.priority_high_rounded, danger)),
                          ]),
                          const SizedBox(height: 22),
                          inventoryDetails(products, snapshot.data?.docs.isNotEmpty == true),
                          const SizedBox(height: 22),
                          stockDistribution(),
                        ]),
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

  Widget topBar() => Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 30),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
        child: Row(children: [
          Text('WaterPure', style: GoogleFonts.manrope(fontSize: 21, fontWeight: FontWeight.w900, color: primaryBlue)),
          Container(height: 22, width: 1, margin: const EdgeInsets.symmetric(horizontal: 18), color: Colors.grey.shade300),
          Text('Cashier Dashboard', style: GoogleFonts.inter(fontSize: 13, color: primaryBlue, fontWeight: FontWeight.w700)),
          const Spacer(),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded), color: textMuted),
          const Icon(Icons.account_circle_rounded, color: primaryBlue),
          const SizedBox(width: 8),
          Text('Cashier', style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w900, color: textDark)),
        ]),
      );

  Widget pageHeader() => Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Monitor Stocks', style: GoogleFonts.manrope(fontSize: 34, fontWeight: FontWeight.w900, color: textDark)), const SizedBox(height: 4), Text('Real-time inventory levels across the station.', style: GoogleFonts.inter(fontSize: 15, color: textDark))])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFD8E1EF))), child: Row(children: [Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)), const SizedBox(width: 8), Text('Live Monitoring Active', style: GoogleFonts.inter(fontSize: 12, color: textDark, fontWeight: FontWeight.w700))])),
      ]);

  Widget alertBanner(int low) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFFFFDAD6), borderRadius: BorderRadius.circular(14), border: const Border(left: BorderSide(color: danger, width: 4))),
        child: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: danger),
          const SizedBox(width: 18),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Some products are running low. Please inform the Owner.', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFF93000A))), const SizedBox(height: 4), Text('$low products have reached their critical threshold.', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF93000A).withOpacity(0.85)))])),
        ]),
      );

  Widget stockSummaryCard(String title, String value, IconData icon, Color color) => Container(
        padding: const EdgeInsets.all(22),
        decoration: cardDecoration(),
        child: Stack(children: [
          Positioned(right: -8, bottom: -14, child: Icon(icon, size: 72, color: color.withOpacity(.06))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: GoogleFonts.inter(fontSize: 14, color: textDark)), const SizedBox(height: 12), Text(value, style: GoogleFonts.manrope(fontSize: 28, fontWeight: FontWeight.w900, color: color))]),
        ]),
      );

  Widget inventoryDetails(List<Map<String, dynamic>> products, bool fromFirestore) => Container(
        width: double.infinity,
        decoration: cardDecoration(),
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(24), child: Row(children: [Text('Inventory Details', style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)), const Spacer(), badge(fromFirestore ? 'Firestore Data' : 'Sample Fallback', fromFirestore ? Colors.green : Colors.orange)])),
          Container(color: const Color(0xFFFAFCFF), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16), child: const Row(children: [HeaderText('Product Name', flex: 3), HeaderText('Container Size', flex: 2), HeaderText('Quantity'), HeaderText('Status'), HeaderText('Last Updated')])) ,
          ...products.map((p) {
            final qty = asInt(p['quantity'] ?? p['stock']);
            final status = asStr(p['status'], fallback: qty <= 25 ? 'Low' : qty <= 150 ? 'Medium' : 'High');
            final color = status.toLowerCase() == 'low' ? danger : status.toLowerCase() == 'medium' ? Colors.orange : Colors.green;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(children: [
                Expanded(flex: 3, child: Row(children: [Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.water_drop_outlined, color: primaryBlue)), const SizedBox(width: 12), Expanded(child: Text(asStr(p['name'], fallback: 'Product'), style: GoogleFonts.inter(fontWeight: FontWeight.w900, color: textDark)))])),
                Expanded(flex: 2, child: Text(asStr(p['containerSize'], fallback: asStr(p['size'], fallback: 'Standard')))),
                Expanded(child: Text('$qty')),
                Expanded(child: badge(status, color)),
                Expanded(child: Text('Live', style: GoogleFonts.inter(color: textMuted))),
              ]),
            );
          }),
          Padding(padding: const EdgeInsets.all(16), child: Text('Cashier stock editing is restricted to Station Owner. Please contact management for corrections.', style: GoogleFonts.inter(color: textMuted, fontStyle: FontStyle.italic))),
        ]),
      );

  Widget stockDistribution() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: cardDecoration(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Stock Distribution', style: GoogleFonts.manrope(fontSize: 18, fontWeight: FontWeight.w800, color: textDark)),
          const SizedBox(height: 20),
          bar('Drinking Water', .72, '72%'),
          bar('Mineral Water', .18, '18%'),
          bar('Accessories', .10, '10%'),
        ]),
      );

  Widget bar(String label, double value, String percent) => Padding(padding: const EdgeInsets.only(bottom: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Text(label, style: GoogleFonts.inter(color: textDark)), const Spacer(), Text(percent, style: GoogleFonts.inter(color: textDark))]), const SizedBox(height: 8), LinearProgressIndicator(value: value, minHeight: 8, backgroundColor: const Color(0xFFEAF0F8), color: primaryBlue, borderRadius: BorderRadius.circular(10))]));

  Widget badge(String text, Color color) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(16)), child: Text(text, style: GoogleFonts.inter(fontSize: 11, color: color, fontWeight: FontWeight.w900)));
  BoxDecoration cardDecoration() => BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), border: Border.all(color: const Color(0xFFEAF0F8)), boxShadow: [BoxShadow(color: primaryBlue.withOpacity(.06), blurRadius: 22, offset: const Offset(0, 10))]);
}

class HeaderText extends StatelessWidget {
  final String text;
  final int flex;
  const HeaderText(this.text, {super.key, this.flex = 1});
  @override
  Widget build(BuildContext context) => Expanded(flex: flex, child: Text(text.toUpperCase(), style: GoogleFonts.inter(fontSize: 11, letterSpacing: 1.1, color: const Color(0xFF5D6B82), fontWeight: FontWeight.w900)));
}
