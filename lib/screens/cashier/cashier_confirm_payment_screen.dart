import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'cashier_sidebar.dart';

class CashierConfirmPaymentScreen extends StatefulWidget {
  const CashierConfirmPaymentScreen({super.key});

  @override
  State<CashierConfirmPaymentScreen> createState() =>
      _CashierConfirmPaymentScreenState();
}

class _CashierConfirmPaymentScreenState
    extends State<CashierConfirmPaymentScreen> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color darkBlue = Color(0xFF003DA2);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  final TextEditingController referenceController = TextEditingController();
  final TextEditingController amountPaidController = TextEditingController();

  String paymentMethod = 'Cash on Delivery';
  String? selectedOrderId;
  bool confirming = false;

  @override
  void dispose() {
    referenceController.dispose();
    amountPaidController.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> ordersStream() {
    return FirebaseFirestore.instance.collection('orders').snapshots();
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

  String peso(num value) => '₱${value.toStringAsFixed(2)}';

  List<QueryDocumentSnapshot<Map<String, dynamic>>> pendingOrders(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    final list = docs.where((doc) {
      final data = doc.data();
      final status =
      asStr(data['paymentStatus'], fallback: 'unpaid').toLowerCase();

      return status == 'unpaid' ||
          status == 'pending' ||
          status == 'pending_verification';
    }).toList();

    list.sort((a, b) {
      final aTime = a.data()['createdAt'];
      final bTime = b.data()['createdAt'];

      final aMs = aTime is Timestamp ? aTime.millisecondsSinceEpoch : 0;
      final bMs = bTime is Timestamp ? bTime.millisecondsSinceEpoch : 0;

      return bMs.compareTo(aMs);
    });

    return list;
  }

  QueryDocumentSnapshot<Map<String, dynamic>>? getSelectedOrder(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    if (docs.isEmpty) return null;

    if (selectedOrderId == null || selectedOrderId!.isEmpty) {
      return docs.first;
    }

    final matchedDocs = docs.where((doc) => doc.id == selectedOrderId).toList();

    if (matchedDocs.isEmpty) {
      return docs.first;
    }

    return matchedDocs.first;
  }

  String orderNumber(Map<String, dynamic> data, String id) {
    final safeId = id.length >= 6 ? id.substring(0, 6).toUpperCase() : id;
    return asStr(data['orderNumber'], fallback: '#$safeId');
  }

  String customerName(Map<String, dynamic> data) {
    return asStr(
      data['customerName'],
      fallback: asStr(data['name'], fallback: 'Customer'),
    );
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

  String productShort(Map<String, dynamic> data) {
    final items = data['items'];

    if (items is List && items.isNotEmpty) {
      final item = items.first;

      if (item is Map) {
        return asStr(item['name'], fallback: 'Water Product');
      }
    }

    return asStr(data['productName'], fallback: 'Water Product');
  }

  bool needsReferenceNumber() {
    final method = paymentMethod.toLowerCase();

    return method == 'gcash' ||
        method == 'maya' ||
        method == 'digital wallet' ||
        method == 'e-wallet';
  }

  void selectOrder(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();

    setState(() {
      selectedOrderId = doc.id;
      amountPaidController.text = asNum(data['totalAmount']).toStringAsFixed(2);

      paymentMethod = asStr(
        data['paymentMethod'],
        fallback: 'Cash on Delivery',
      );

      referenceController.text = asStr(data['paymentReference']);
    });
  }

  Future<void> confirmOrderPayment(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) async {
    if (confirming) return;

    final data = doc.data();
    final total = asNum(data['totalAmount']);
    final paid = asNum(amountPaidController.text.trim());

    if (paid < total) {
      showMessage('Amount paid is less than the total amount due.');
      return;
    }

    if (needsReferenceNumber() && referenceController.text.trim().isEmpty) {
      showMessage('Reference number is required for $paymentMethod.');
      return;
    }

    setState(() {
      confirming = true;
    });

    try {
      final batch = FirebaseFirestore.instance.batch();

      final orderRef =
      FirebaseFirestore.instance.collection('orders').doc(doc.id);

      final paymentRef =
      FirebaseFirestore.instance.collection('payments').doc();

      batch.update(orderRef, {
        'paymentStatus': 'paid',
        'deliveryStatus': 'preparing',
        'paymentMethod': paymentMethod,
        'paymentReference': referenceController.text.trim(),
        'amountPaid': paid,
        'verifiedBy': 'Cashier',
        'verifiedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(paymentRef, {
        'orderId': doc.id,
        'orderNumber': orderNumber(data, doc.id),
        'customerId': data['customerId'],
        'customerName': customerName(data),
        'productName': productShort(data),
        'amount': total,
        'amountPaid': paid,
        'paymentMethod': paymentMethod,
        'referenceNumber': referenceController.text.trim(),
        'status': 'paid',
        'verifiedBy': 'Cashier',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            icon: const Icon(
              Icons.check_circle_rounded,
              color: Colors.green,
              size: 54,
            ),
            title: const Text('Payment Confirmed!'),
            content: Text(
              '${orderNumber(data, doc.id)} is now paid. Customer tracking is set to Preparing.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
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

      setState(() {
        selectedOrderId = null;
        referenceController.clear();
        amountPaidController.clear();
        paymentMethod = 'Cash on Delivery';
      });
    } catch (e) {
      showMessage('Payment confirmation failed: $e');
    }

    if (mounted) {
      setState(() {
        confirming = false;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Row(
        children: [
          const CashierSidebar(activeIndex: 3),
          Expanded(
            child: Column(
              children: [
                topBar(),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: ordersStream(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Unable to load Firestore orders: ${snapshot.error}',
                          ),
                        );
                      }

                      final docs = pendingOrders(snapshot.data?.docs ?? []);
                      final selected = getSelectedOrder(docs);

                      if (selected != null &&
                          (selectedOrderId == null ||
                              selectedOrderId!.isEmpty ||
                              !docs.any((doc) => doc.id == selectedOrderId))) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!mounted) return;

                          setState(() {
                            selectedOrderId = selected.id;
                            amountPaidController.text = asNum(
                              selected.data()['totalAmount'],
                            ).toStringAsFixed(2);

                            paymentMethod = asStr(
                              selected.data()['paymentMethod'],
                              fallback: 'Cash on Delivery',
                            );

                            referenceController.text = asStr(
                              selected.data()['paymentReference'],
                            );
                          });
                        });
                      }

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: pendingTransactionsCard(docs),
                                ),
                                const SizedBox(width: 28),
                                Expanded(
                                  child: paymentPanel(selected),
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),
                            verifiedTimeline(),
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
        color: Colors.white.withOpacity(0.95),
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Text(
            'Confirm Payment',
            style: GoogleFonts.manrope(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: textDark,
            ),
          ),
          const SizedBox(width: 14),
          statusBadge('Cashier Dashboard', darkBlue),
          const Spacer(),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
            color: textMuted,
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.account_circle_outlined),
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
                'Cashier',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: textDark,
                ),
              ),
              Text(
                'Station Alpha',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget pendingTransactionsCard(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    return Container(
      decoration: cardDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pending Transactions',
                        style: GoogleFonts.manrope(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Awaiting confirmation for ${docs.length} orders from Firestore',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                statusBadge('Live', Colors.green),
              ],
            ),
          ),
          Container(
            color: const Color(0xFFFAFCFF),
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
            child: const Row(
              children: [
                HeaderText('Transaction ID', flex: 2),
                HeaderText('Customer Name', flex: 2),
                HeaderText('Product', flex: 2),
                HeaderText('Total', flex: 1),
                HeaderText('Status', flex: 1),
                HeaderText('Action', flex: 1, center: true),
              ],
            ),
          ),
          if (docs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(30),
              child: Text(
                'No pending orders found. Customer orders will appear here after they submit payment.',
                style: GoogleFonts.inter(color: textMuted),
              ),
            )
          else
            ...docs.map((doc) {
              final data = doc.data();
              final selected = doc.id == selectedOrderId;
              final status = asStr(data['paymentStatus'], fallback: 'unpaid');

              return InkWell(
                onTap: () => selectOrder(doc),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFEAF2FF).withOpacity(0.65)
                        : Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade100),
                      left: selected
                          ? const BorderSide(
                        color: primaryBlue,
                        width: 4,
                      )
                          : BorderSide.none,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          orderNumber(data, doc.id),
                          style: GoogleFonts.inter(
                            color: primaryBlue,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customerName(data),
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w900,
                                color: textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            statusBadge(
                              asStr(data['orderType'], fallback: 'Online'),
                              const Color(0xFF0A8754),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          productSummary(data),
                          style: GoogleFonts.inter(
                            color: textDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          peso(asNum(data['totalAmount'])),
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w900,
                            color: textDark,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: statusBadge(
                          status.replaceAll('_', ' '),
                          Colors.orange,
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Align(
                          alignment: Alignment.center,
                          child: selected
                              ? const Icon(
                            Icons.check_circle_rounded,
                            color: primaryBlue,
                          )
                              : ElevatedButton(
                            onPressed: () => selectOrder(doc),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryBlue,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Select'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget paymentPanel(
      QueryDocumentSnapshot<Map<String, dynamic>>? selected,
      ) {
    if (selected == null) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: cardDecoration(),
        child: Text(
          'No transaction selected.',
          style: GoogleFonts.inter(color: textMuted),
        ),
      );
    }

    final data = selected.data();
    final total = asNum(data['totalAmount']);

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Panel',
            style: GoogleFonts.manrope(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: textDark,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Process the selected Firestore transaction',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: textMuted,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FB),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFEAF0F8)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      orderNumber(data, selected.id),
                      style: GoogleFonts.inter(
                        color: primaryBlue,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      peso(total),
                      style: GoogleFonts.manrope(
                        color: primaryBlue,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                infoLine('Customer', customerName(data)),
                infoLine('Product', productSummary(data)),
                infoLine(
                  'Payment Method',
                  asStr(data['paymentMethod'], fallback: 'Cash on Delivery'),
                ),
                infoLine(
                  'Current Status',
                  asStr(data['paymentStatus'], fallback: 'unpaid'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          fieldLabel('Payment Method'),
          const SizedBox(height: 8),
          readOnlyPaymentMethodBox(),
          const SizedBox(height: 18),
          fieldLabel('Reference Number'),
          const SizedBox(height: 8),
          TextField(
            controller: referenceController,
            readOnly: !needsReferenceNumber(),
            decoration: inputDecoration(
              needsReferenceNumber()
                  ? 'Enter transaction reference'
                  : 'Not required for $paymentMethod',
            ),
          ),
          const SizedBox(height: 18),
          fieldLabel('Amount Paid'),
          const SizedBox(height: 8),
          TextField(
            controller: amountPaidController,
            keyboardType: TextInputType.number,
            decoration: inputDecoration('0.00').copyWith(
              prefixText: '₱ ',
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: confirming
                  ? null
                  : () {
                confirmOrderPayment(selected);
              },
              icon: confirming
                  ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(confirming ? 'Confirming...' : 'Confirm Payment'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: GoogleFonts.inter(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget readOnlyPaymentMethodBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F6FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD8E1EF)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.payments_outlined,
            color: primaryBlue,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              paymentMethod,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: textDark,
              ),
            ),
          ),
          Text(
            'Selected by customer',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget verifiedTimeline() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('payments').snapshots(),
      builder: (context, snapshot) {
        final docs = (snapshot.data?.docs ?? [])
            .where((doc) => asStr(doc.data()['status']) == 'paid')
            .take(4)
            .toList();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Verified Status Timeline',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  letterSpacing: 1.3,
                  color: textMuted,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              if (docs.isEmpty)
                Text(
                  'No verified payments yet.',
                  style: GoogleFonts.inter(color: textMuted),
                )
              else
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: docs.map((doc) {
                    final data = doc.data();

                    return Container(
                      width: 190,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9FBEF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFC8F3D6),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${asStr(data['orderNumber'], fallback: 'Order')} Paid',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w800,
                                color: textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 10,
                letterSpacing: 1.1,
                color: textMuted,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w800,
                color: textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget fieldLabel(String label) {
    return Text(
      label.toUpperCase(),
      style: GoogleFonts.inter(
        fontSize: 12,
        letterSpacing: 1.1,
        color: textMuted,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  InputDecoration inputDecoration([String? hint, String? prefix]) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefix,
      filled: true,
      fillColor: const Color(0xFFF7F9FB),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD8E1EF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD8E1EF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: primaryBlue,
          width: 1.5,
        ),
      ),
    );
  }

  Widget statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  BoxDecoration cardDecoration() {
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

class HeaderText extends StatelessWidget {
  final String text;
  final int flex;
  final bool center;

  const HeaderText(
      this.text, {
        super.key,
        this.flex = 1,
        this.center = false,
      });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text.toUpperCase(),
        textAlign: center ? TextAlign.center : TextAlign.left,
        style: GoogleFonts.inter(
          fontSize: 11,
          letterSpacing: 1.2,
          color: const Color(0xFF5D6B82),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
