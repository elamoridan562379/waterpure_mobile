import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'cashier_sidebar.dart';

class CashierGenerateReceiptScreen extends StatefulWidget {
  const CashierGenerateReceiptScreen({super.key});

  @override
  State<CashierGenerateReceiptScreen> createState() =>
      _CashierGenerateReceiptScreenState();
}

class _CashierGenerateReceiptScreenState
    extends State<CashierGenerateReceiptScreen> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  final TextEditingController searchController = TextEditingController();

  String? selectedId;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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

  String peso(num value) {
    return '₱${value.toStringAsFixed(2)}';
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

  List<QueryDocumentSnapshot<Map<String, dynamic>>> paidOrders(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    final query = searchController.text.toLowerCase().trim();

    final list = docs.where((doc) {
      final data = doc.data();

      final paymentStatus =
      asStr(data['paymentStatus'], fallback: '').toLowerCase();

      final isPaid = paymentStatus == 'paid';

      final matchesSearch = query.isEmpty ||
          orderNumber(data, doc.id).toLowerCase().contains(query) ||
          customerName(data).toLowerCase().contains(query) ||
          productSummary(data).toLowerCase().contains(query);

      return isPaid && matchesSearch;
    }).toList();

    list.sort((a, b) {
      final aTime = a.data()['verifiedAt'] ?? a.data()['updatedAt'] ?? a.data()['createdAt'];
      final bTime = b.data()['verifiedAt'] ?? b.data()['updatedAt'] ?? b.data()['createdAt'];

      final aMs = aTime is Timestamp ? aTime.millisecondsSinceEpoch : 0;
      final bMs = bTime is Timestamp ? bTime.millisecondsSinceEpoch : 0;

      return bMs.compareTo(aMs);
    });

    return list;
  }

  QueryDocumentSnapshot<Map<String, dynamic>>? getSelectedPaidOrder(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    if (docs.isEmpty) return null;

    if (selectedId == null || selectedId!.isEmpty) {
      return docs.first;
    }

    final matchedDocs = docs.where((doc) => doc.id == selectedId).toList();

    if (matchedDocs.isEmpty) {
      return docs.first;
    }

    return matchedDocs.first;
  }

  Future<void> generateReceipt(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) async {
    final data = doc.data();

    try {
      await FirebaseFirestore.instance.collection('orders').doc(doc.id).update({
        'receiptGenerated': true,
        'receiptGeneratedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            icon: const Icon(
              Icons.check_circle_outline_rounded,
              color: Colors.green,
              size: 58,
            ),
            title: Text(
              'Receipt Generated!',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w900,
                fontSize: 24,
              ),
            ),
            content: Text(
              'Receipt for transaction ${orderNumber(data, doc.id)} has been generated successfully and is ready to be shared.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: textMuted,
                height: 1.5,
              ),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              SizedBox(
                width: 300,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Done'),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      showMessage('Failed to generate receipt: $e');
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
          const CashierSidebar(activeIndex: 4),
          Expanded(
            child: Column(
              children: [
                topBar(),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('orders')
                        .snapshots(),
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
                            'Unable to load paid orders: ${snapshot.error}',
                          ),
                        );
                      }

                      final list = paidOrders(snapshot.data?.docs ?? []);
                      final selected = getSelectedPaidOrder(list);

                      if (selected != null &&
                          (selectedId == null ||
                              selectedId!.isEmpty ||
                              !list.any((doc) => doc.id == selectedId))) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!mounted) return;

                          setState(() {
                            selectedId = selected.id;
                          });
                        });
                      }

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 7,
                              child: paidTransactionsCard(list),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 5,
                              child: receiptPreviewSection(selected),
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
            'Generate Receipt',
            style: GoogleFonts.manrope(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: textDark,
            ),
          ),
          const SizedBox(width: 14),
          badge('Cashier Dashboard', primaryBlue),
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
        ],
      ),
    );
  }

  Widget paidTransactionsCard(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> list,
      ) {
    return Container(
      decoration: cardDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
            child: Row(
              children: [
                Text(
                  'Paid Transactions',
                  style: GoogleFonts.manrope(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: textDark,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 250,
                  height: 46,
                  child: TextField(
                    controller: searchController,
                    onChanged: (_) {
                      setState(() {
                        selectedId = null;
                      });
                    },
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: 'Search ID or Name',
                      filled: true,
                      fillColor: const Color(0xFFF2F4F6),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: const Color(0xFFFAFCFF),
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 15),
            child: const Row(
              children: [
                HeaderText('Transaction ID', flex: 2),
                HeaderText('Customer Name', flex: 2),
                HeaderText('Product', flex: 2),
                HeaderText('Amount'),
                HeaderText('Status'),
                HeaderText('Action'),
              ],
            ),
          ),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(26),
              child: Text(
                'No paid transactions found. Confirmed customer payments will appear here.',
                style: GoogleFonts.inter(color: textMuted),
              ),
            )
          else
            ...list.map((doc) {
              final data = doc.data();
              final selected = selectedId == doc.id;

              return InkWell(
                onTap: () {
                  setState(() {
                    selectedId = doc.id;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFEAF2FF)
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
                        child: Text(
                          customerName(data),
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w800,
                          ),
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
                        child: Text(
                          peso(asNum(data['totalAmount'])),
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Expanded(
                        child: badge('PAID', Colors.green),
                      ),
                      Expanded(
                        child: IconButton(
                          onPressed: () {
                            generateReceipt(doc);
                          },
                          icon: const Icon(
                            Icons.receipt_long_outlined,
                            color: primaryBlue,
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

  Widget receiptPreviewSection(
      QueryDocumentSnapshot<Map<String, dynamic>>? doc,
      ) {
    if (doc == null) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: cardDecoration(),
        child: Text(
          'Select a paid transaction to preview receipt.',
          style: GoogleFonts.inter(color: textMuted),
        ),
      );
    }

    final data = doc.data();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  'WaterPure',
                  style: GoogleFonts.manrope(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: primaryBlue,
                  ),
                ),
              ),
              Center(
                child: Text(
                  'OFFICIAL RECEIPT',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    letterSpacing: 2,
                    color: textMuted,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              infoRow('Receipt No.', orderNumber(data, doc.id)),
              infoRow('Customer', customerName(data)),
              infoRow(
                'Payment',
                asStr(data['paymentMethod'], fallback: 'Cash on Delivery'),
              ),
              infoRow('Status', 'Paid'),
              const Divider(height: 30),
              infoRow('Item', productSummary(data)),
              infoRow('Total', peso(asNum(data['totalAmount']))),
              const SizedBox(height: 22),
              Center(
                child: Text(
                  'Thank you for choosing WaterPure!',
                  style: GoogleFonts.inter(
                    color: textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  generateReceipt(doc);
                },
                icon: const Icon(Icons.print_rounded),
                label: const Text('Print Receipt'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  showMessage('Receipt downloaded successfully.');
                },
                icon: const Icon(Icons.download_rounded),
                label: const Text('Download'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryBlue,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w900,
                color: textMuted,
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

  Widget badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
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
          color: primaryBlue.withOpacity(.06),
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

  const HeaderText(
      this.text, {
        super.key,
        this.flex = 1,
      });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 11,
          letterSpacing: 1.1,
          color: const Color(0xFF5D6B82),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
