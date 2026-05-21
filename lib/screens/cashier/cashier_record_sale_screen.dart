import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'cashier_sidebar.dart';

class CashierRecordSaleScreen extends StatefulWidget {
  const CashierRecordSaleScreen({super.key});

  @override
  State<CashierRecordSaleScreen> createState() => _CashierRecordSaleScreenState();
}

class _CashierRecordSaleScreenState extends State<CashierRecordSaleScreen> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  final customerController = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  final notesController = TextEditingController();
  String selectedProduct = 'Purified Water';
  String selectedContainer = '5 Gallon Slim';
  String paymentMethod = 'Cash';
  bool saving = false;

  final Map<String, double> prices = const {
    'Purified Water': 35,
    'Mineral Water': 40,
    'Alkaline Water': 50,
    'Distilled Water': 12,
  };

  int get quantity => int.tryParse(quantityController.text.trim()) ?? 1;
  double get pricePerItem => prices[selectedProduct] ?? 35;
  double get totalAmount => pricePerItem * quantity;

  @override
  void dispose() {
    customerController.dispose();
    quantityController.dispose();
    notesController.dispose();
    super.dispose();
  }

  String peso(num value) => '₱${value.toStringAsFixed(2)}';

  Future<void> saveSale() async {
    final customer = customerController.text.trim();
    if (customer.isEmpty) {
      showMessage('Please enter customer name.');
      return;
    }
    if (quantity <= 0) {
      showMessage('Quantity must be greater than 0.');
      return;
    }

    setState(() => saving = true);
    try {
      final doc = FirebaseFirestore.instance.collection('orders').doc();
      final orderNumber = '#WP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      final paid = paymentMethod == 'Cash';

      await doc.set({
        'orderNumber': orderNumber,
        'customerName': customer,
        'customerId': 'walk_in',
        'orderType': 'Walk-in',
        'items': [
          {
            'name': selectedProduct,
            'containerSize': selectedContainer,
            'quantity': quantity,
            'price': pricePerItem,
            'total': totalAmount,
          }
        ],
        'productName': selectedProduct,
        'containerSize': selectedContainer,
        'quantity': quantity,
        'price': pricePerItem,
        'totalAmount': totalAmount,
        'paymentMethod': paymentMethod,
        'paymentStatus': paid ? 'paid' : 'unpaid',
        'deliveryStatus': paid ? 'preparing' : 'waiting_payment',
        'notes': notesController.text.trim(),
        'createdBy': 'Cashier',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (paid) {
        await FirebaseFirestore.instance.collection('payments').add({
          'orderId': doc.id,
          'orderNumber': orderNumber,
          'customerId': 'walk_in',
          'customerName': customer,
          'productName': selectedProduct,
          'amount': totalAmount,
          'amountPaid': totalAmount,
          'paymentMethod': paymentMethod,
          'status': 'paid',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      clearForm();
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 52),
          title: const Text('Sale Saved!'),
          content: Text('Sale $orderNumber was saved to Firestore.'),
          actions: [ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ),
      );
    } catch (e) {
      showMessage('Firestore sale save failed: $e');
    }
    if (mounted) setState(() => saving = false);
  }

  void clearForm() {
    setState(() {
      customerController.clear();
      quantityController.text = '1';
      notesController.clear();
      selectedProduct = 'Purified Water';
      selectedContainer = '5 Gallon Slim';
      paymentMethod = 'Cash';
    });
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Row(
        children: [
          const CashierSidebar(activeIndex: 2),
          Expanded(
            child: Column(
              children: [
                topBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 2, child: saleFormCard()),
                            const SizedBox(width: 18),
                            Expanded(child: totalAmountCard()),
                          ],
                        ),
                        const SizedBox(height: 20),
                        recentSalesTable(),
                      ],
                    ),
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
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 34),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
      child: Row(
        children: [
          Text('Record Sale', style: GoogleFonts.manrope(fontSize: 24, fontWeight: FontWeight.w900, color: textDark)),
          const SizedBox(width: 14),
          badge('Cashier Dashboard', primaryBlue),
          const Spacer(),
          Text('CASHIER DASHBOARD', style: GoogleFonts.inter(fontSize: 11, letterSpacing: 2, color: textMuted, fontWeight: FontWeight.w800)),
          const SizedBox(width: 24),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded), color: primaryBlue),
          IconButton(onPressed: () {}, icon: const Icon(Icons.account_circle_outlined), color: primaryBlue),
        ],
      ),
    );
  }

  Widget saleFormCard() {
    return Container(
      padding: const EdgeInsets.all(34),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('New Sale Transaction', style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)),
                    const SizedBox(height: 4),
                    Text('Fill in the details to record a new transaction.', style: GoogleFonts.inter(fontSize: 15, color: textMuted)),
                  ],
                ),
              ),
              badge('SYSTEM ONLINE', Colors.green),
            ],
          ),
          const SizedBox(height: 34),
          Row(
            children: [
              Expanded(child: fieldBlock('Customer Name', TextField(controller: customerController, decoration: inputDecoration('Enter customer name')))),
              const SizedBox(width: 24),
              Expanded(
                child: fieldBlock(
                  'Product',
                  DropdownButtonFormField<String>(
                    value: selectedProduct,
                    decoration: inputDecoration(null),
                    items: prices.keys.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (value) => setState(() => selectedProduct = value ?? selectedProduct),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: fieldBlock(
                  'Container Size',
                  DropdownButtonFormField<String>(
                    value: selectedContainer,
                    decoration: inputDecoration(null),
                    items: const [
                      DropdownMenuItem(value: '5 Gallon Slim', child: Text('5 Gallon Slim')),
                      DropdownMenuItem(value: '5 Gallon Round', child: Text('5 Gallon Round')),
                      DropdownMenuItem(value: '1 Liter Bottle', child: Text('1 Liter Bottle')),
                      DropdownMenuItem(value: '500ml Bottle', child: Text('500ml Bottle')),
                    ],
                    onChanged: (value) => setState(() => selectedContainer = value ?? selectedContainer),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: fieldBlock('Quantity', TextField(controller: quantityController, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: inputDecoration('1')))),
                    const SizedBox(width: 16),
                    Expanded(child: fieldBlock('Price per Item', TextField(enabled: false, decoration: inputDecoration(peso(pricePerItem))))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          fieldBlock('Payment Method', DropdownButtonFormField<String>(value: paymentMethod, decoration: inputDecoration(null), items: const [DropdownMenuItem(value: 'Cash', child: Text('Cash')), DropdownMenuItem(value: 'Pending Payment', child: Text('Pending Payment'))], onChanged: (value) => setState(() => paymentMethod = value ?? paymentMethod))),
          const SizedBox(height: 22),
          fieldBlock('Notes Optional', TextField(controller: notesController, minLines: 3, maxLines: 4, decoration: inputDecoration('Add any specific instruction...'))),
          const SizedBox(height: 30),
          Row(
            children: [
              OutlinedButton(onPressed: clearForm, style: OutlinedButton.styleFrom(foregroundColor: primaryBlue, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18)), child: const Text('Clear Form')),
              const SizedBox(width: 18),
              TextButton(onPressed: clearForm, child: const Text('Cancel')),
              const Spacer(),
              SizedBox(
                height: 56,
                width: 180,
                child: ElevatedButton(
                  onPressed: saving ? null : saveSale,
                  style: ElevatedButton.styleFrom(backgroundColor: primaryBlue, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save Sale'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget totalAmountCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [primaryBlue, cyanBlue]), borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: primaryBlue.withOpacity(0.18), blurRadius: 18, offset: const Offset(0, 8))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('TOTAL AMOUNT DUE', style: GoogleFonts.inter(fontSize: 14, letterSpacing: 1.5, color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 24),
          Text(peso(totalAmount), style: GoogleFonts.manrope(fontSize: 44, color: Colors.white, fontWeight: FontWeight.w900)),
          const SizedBox(height: 28),
          Row(children: [Text('Payment Method', style: GoogleFonts.inter(color: Colors.white)), const Spacer(), Text(paymentMethod, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w900))]),
        ],
      ),
    );
  }

  Widget recentSalesTable() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final walkIn = docs.where((d) => d.data()['createdBy'] == 'Cashier' || d.data()['orderType'] == 'Walk-in').toList();
        return Container(
          width: double.infinity,
          decoration: cardDecoration(),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(children: [Text('Recent Sales', style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)), const Spacer(), Text('Saved in Firestore', style: GoogleFonts.inter(color: primaryBlue, fontWeight: FontWeight.w800))]),
              ),
              Container(color: const Color(0xFFFAFCFF), padding: const EdgeInsets.all(18), child: const Row(children: [HeaderText('Sale ID', flex: 2), HeaderText('Customer', flex: 2), HeaderText('Product', flex: 2), HeaderText('Qty'), HeaderText('Total'), HeaderText('Status')])) ,
              if (walkIn.isEmpty)
                Padding(padding: const EdgeInsets.all(28), child: Text('No cashier sales yet.', style: GoogleFonts.inter(color: textMuted)))
              else
                ...walkIn.take(8).map((doc) {
                  final d = doc.data();
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    child: Row(children: [
                      Expanded(flex: 2, child: Text(asStr(d['orderNumber'], fallback: '#${doc.id.substring(0, 6).toUpperCase()}'), style: GoogleFonts.inter(color: primaryBlue, fontWeight: FontWeight.w900))),
                      Expanded(flex: 2, child: Text(asStr(d['customerName'], fallback: 'Customer'), style: GoogleFonts.inter(fontWeight: FontWeight.w800))),
                      Expanded(flex: 2, child: Text(asStr(d['productName'], fallback: 'Water Product'))),
                      Expanded(child: Text('${d['quantity'] ?? 1}')),
                      Expanded(child: Text(peso(asNum(d['totalAmount'])), style: GoogleFonts.inter(fontWeight: FontWeight.w900))),
                      Expanded(child: badge(asStr(d['paymentStatus'], fallback: 'unpaid'), asStr(d['paymentStatus']) == 'paid' ? Colors.green : Colors.orange)),
                    ]),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  String asStr(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  double asNum(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  Widget fieldBlock(String label, Widget child) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: GoogleFonts.inter(fontSize: 14, color: textDark, fontWeight: FontWeight.w700)), const SizedBox(height: 8), child]);

  InputDecoration inputDecoration(String? hint) => InputDecoration(hintText: hint, filled: true, fillColor: const Color(0xFFF2F6FB), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFD8E1EF))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFD8E1EF))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: primaryBlue, width: 1.5)));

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
