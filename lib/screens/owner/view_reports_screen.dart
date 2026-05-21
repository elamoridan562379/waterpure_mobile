import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'monitor_stocks_screen.dart';
import '../auth/login_screen.dart';
import 'owner_dashboard.dart';
import 'manage_subscription_screen.dart';

class ViewReportsScreen extends StatefulWidget {
  const ViewReportsScreen({super.key});

  @override
  State<ViewReportsScreen> createState() => _ViewReportsScreenState();
}

class _ViewReportsScreenState extends State<ViewReportsScreen> {
  static const Color primaryBlueColor = Color(0xFF0052D4);
  static const Color darkBlueColor = Color(0xFF003DA2);
  static const Color cyanBlueColor = Color(0xFF00D2FF);
  static const Color bgColor = Color(0xFFF7F9FB);
  static const Color textDarkColor = Color(0xFF191C1E);
  static const Color textMutedColor = Color(0xFF5D6B82);
  static const Color dangerColor = Color(0xFFBA1A1A);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String selectedRange = 'Daily';
  DateTime selectedDate = DateTime.now();
  String stationId = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStationId();
  }

  Future<void> _loadStationId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        setState(() {
          stationId = data['stationId'] ?? data['station'] ?? 'station_default';
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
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

  Future<void> pickDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime.now(),
    );
    if (pickedDate != null) {
      setState(() => selectedDate = pickedDate);
    }
  }

  String get formattedDate {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[selectedDate.month - 1]} ${selectedDate.day}, ${selectedDate.year}';
  }

  void generateReport() => showMessage('$selectedRange report generated for $formattedDate.');
  void exportPdf() => showMessage('Report exported as PDF.');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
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
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        _filterSection(),
                        const SizedBox(height: 18),
                        _summaryCards(),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 2, child: _salesTrendCard()),
                            const SizedBox(width: 18),
                            Expanded(child: _dailyTargetCard()),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _transactionReportTable(),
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
        backgroundColor: primaryBlueColor,
        foregroundColor: Colors.white,
        onPressed: exportPdf,
        child: const Icon(Icons.file_download_outlined),
      ),
    );
  }

  Widget _sideBar() {
    return Container(
      width: 250,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFCFF),
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 18, offset: const Offset(5, 0))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 44, width: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [primaryBlueColor, cyanBlueColor]),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.water_drop_outlined, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('WaterPure', style: GoogleFonts.manrope(fontSize: 24, fontWeight: FontWeight.w800, color: primaryBlueColor)),
                  Text('OWNER DASHBOARD', style: GoogleFonts.inter(fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w800, color: Colors.blueGrey)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 42),
          _navItem(Icons.dashboard_rounded, 'Dashboard', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OwnerDashboard()))),
          _navItem(Icons.payments_outlined, 'Manage Subscription', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageSubscriptionScreen()))),
          _navItem(Icons.insights_rounded, 'View Reports', true, () {}),
          _navItem(Icons.inventory_2_outlined, 'Monitor Stocks', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MonitorStocksScreen()))),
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
                  Text('Logout', style: GoogleFonts.inter(color: Colors.red, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool active, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(
            color: active ? primaryBlueColor : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: active ? [BoxShadow(color: primaryBlueColor.withOpacity(0.22), blurRadius: 14, offset: const Offset(0, 6))] : [],
          ),
          child: Row(
            children: [
              Icon(icon, color: active ? Colors.white : const Color(0xFF5D6B82)),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: active ? Colors.white : const Color(0xFF334155)))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.92), border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
      child: Row(
        children: [
          Text('View Reports', style: GoogleFonts.manrope(fontSize: 26, fontWeight: FontWeight.w800, color: primaryBlueColor)),
          const Spacer(),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded), color: textMutedColor),
          Container(height: 32, width: 1, margin: const EdgeInsets.symmetric(horizontal: 16), color: Colors.grey.shade300),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Owner', style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w800, color: textDarkColor)),
              Text('STATION OWNER', style: GoogleFonts.inter(fontSize: 9, letterSpacing: 0.6, color: textMutedColor, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(width: 12),
          const CircleAvatar(radius: 19, backgroundColor: Color(0xFF0052D4), child: Icon(Icons.person, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _filterSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _filterBlock(
              label: 'Time Range',
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: const Color(0xFFECEEF0), borderRadius: BorderRadius.circular(13)),
                child: Row(
                  children: [
                    _rangeButton('Daily', selectedRange == 'Daily', () => setState(() => selectedRange = 'Daily')),
                    _rangeButton('Weekly', selectedRange == 'Weekly', () => setState(() => selectedRange = 'Weekly')),
                    _rangeButton('Monthly', selectedRange == 'Monthly', () => setState(() => selectedRange = 'Monthly')),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: _filterBlock(
              label: 'Select Date',
              child: InkWell(
                onTap: pickDate,
                borderRadius: BorderRadius.circular(13),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: const Color(0xFFF2F4F6), borderRadius: BorderRadius.circular(13)),
                  child: Row(
                    children: [
                      Text(formattedDate, style: GoogleFonts.inter(fontSize: 14, color: textDarkColor, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      const Icon(Icons.calendar_today_outlined, size: 18, color: Color(0xFF5D6B82)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0052D4), Color(0xFF00D2FF)]),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [BoxShadow(color: const Color(0xFF0052D4).withOpacity(0.18), blurRadius: 16, offset: const Offset(0, 7))],
            ),
            child: ElevatedButton.icon(
              onPressed: generateReport,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Generate Report'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                textStyle: GoogleFonts.inter(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: exportPdf,
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('Export PDF'),
            style: OutlinedButton.styleFrom(
              foregroundColor: darkBlueColor,
              side: const BorderSide(color: darkBlueColor),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
              textStyle: GoogleFonts.inter(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rangeButton(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))] : [],
          ),
          child: Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: active ? const Color(0xFF003DA2) : const Color(0xFF5D6B82))),
        ),
      ),
    );
  }

  Widget _filterBlock({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: GoogleFonts.inter(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w800, color: textMutedColor)),
        const SizedBox(height: 9),
        child,
      ],
    );
  }

  Widget _summaryCards() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('orders').where('stationId', isEqualTo: stationId).snapshots(),
      builder: (context, snapshot) {
        int totalOrders = 0, paidOrders = 0, pendingOrders = 0;
        double totalSales = 0;
        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            totalOrders++;
            final status = data['paymentStatus'] ?? data['status'] ?? '';
            if (status == 'Paid' || status == 'paid') {
              paidOrders++;
              totalSales += (data['totalAmount'] ?? 0).toDouble();
            } else {
              pendingOrders++;
            }
          }
        }
        return Row(
          children: [
            _summaryCard('Total Sales', '₱${totalSales.toStringAsFixed(2)}', 'From all orders', Icons.payments_outlined, textDarkColor, Colors.green),
            const SizedBox(width: 14),
            _summaryCard('Total Orders', totalOrders.toString(), 'Total transactions', Icons.shopping_cart_outlined, textDarkColor, textMutedColor),
            const SizedBox(width: 14),
            _summaryCard('Paid Orders', paidOrders.toString(), '${totalOrders > 0 ? ((paidOrders / totalOrders) * 100).toStringAsFixed(0) : 0}% completed', Icons.check_circle_outline_rounded, Colors.green, Colors.green, progress: true, progressValue: totalOrders > 0 ? paidOrders / totalOrders : 0),
            const SizedBox(width: 14),
            _summaryCard('Pending Orders', pendingOrders.toString(), 'Action Required', Icons.pending_outlined, dangerColor, dangerColor),
          ],
        );
      },
    );
  }

  Widget _summaryCard(String title, String value, String note, IconData icon, Color valueColor, Color noteColor, {bool progress = false, double progressValue = 0}) {
    return Expanded(
      child: Container(
        height: 138,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: const Color(0xFF0052D4).withOpacity(0.06), blurRadius: 24, offset: const Offset(0, 12))],
        ),
        child: Stack(
          children: [
            Positioned(right: -18, bottom: -20, child: Icon(icon, size: 92, color: Colors.black.withOpacity(0.04))),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title.toUpperCase(), style: GoogleFonts.inter(fontSize: 12, letterSpacing: 1.3, fontWeight: FontWeight.w800, color: const Color(0xFF5D6B82))),
                const SizedBox(height: 8),
                Text(value, style: GoogleFonts.manrope(fontSize: 27, fontWeight: FontWeight.w800, color: valueColor)),
                const SizedBox(height: 12),
                if (progress)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(value: progressValue.clamp(0.0, 1.0), minHeight: 6, backgroundColor: const Color(0xFFECEEF0), valueColor: const AlwaysStoppedAnimation(Colors.green)),
                  )
                else
                  Text(note, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: noteColor)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _salesTrendCard() {
    return Container(
      height: 410,
      padding: const EdgeInsets.all(32),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sales Trend', style: GoogleFonts.manrope(fontSize: 23, fontWeight: FontWeight.w800, color: textDarkColor)),
                  const SizedBox(height: 4),
                  Text('Real-time revenue performance', style: GoogleFonts.inter(fontSize: 14, color: textMutedColor)),
                ],
              ),
              const Spacer(),
              _legendDot('Current', const Color(0xFF0052D4)),
              const SizedBox(width: 16),
              _legendDot('Previous', const Color(0xFFE0E3E5)),
            ],
          ),
          const SizedBox(height: 32),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('orders').where('stationId', isEqualTo: stationId).snapshots(),
              builder: (context, snapshot) {
                List<double> dailySales = List.filled(7, 0.0);
                if (snapshot.hasData) {
                  for (var doc in snapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final createdAt = data['createdAt'] as Timestamp?;
                    if (createdAt != null) {
                      final day = createdAt.toDate().weekday - 1;
                      if (day >= 0 && day < 7) dailySales[day] += (data['totalAmount'] ?? 0).toDouble();
                    }
                  }
                }
                final maxSale = dailySales.reduce((a, b) => a > b ? a : b);
                const days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (index) {
                    double height = maxSale > 0 ? dailySales[index] / maxSale : 0.0;
                    height = height.clamp(0.0, 1.0);
                    final isCurrent = index >= 3;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: height,
                                  widthFactor: 1,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isCurrent ? const Color(0xFF0052D4) : const Color(0xFFEAF2FF),
                                      borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(days[index], style: GoogleFonts.inter(fontSize: 10, letterSpacing: 1.2, color: textMutedColor, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      children: [
        Container(height: 11, width: 11, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: label == 'Current' ? const Color(0xFF191C1E) : const Color(0xFF8A9AB3))),
      ],
    );
  }

  Widget _dailyTargetCard() {
    return Container(
      height: 410,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0052D4), Color(0xFF003DA2)]),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: const Color(0xFF0052D4).withOpacity(0.18), blurRadius: 26, offset: const Offset(0, 12))],
      ),
      child: Stack(
        children: [
          Positioned(right: -54, bottom: -62, child: Icon(Icons.opacity_rounded, size: 190, color: Colors.white.withOpacity(0.10))),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Daily Target', style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 4),
              Text('Gallons dispensed today', style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withOpacity(0.75))),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('2,450', style: GoogleFonts.manrope(fontSize: 48, fontWeight: FontWeight.w900, color: Colors.white)),
                  Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(' / 3k', style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white.withOpacity(0.65)))),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: 0.82, minHeight: 10, backgroundColor: Colors.white.withOpacity(0.20), valueColor: const AlwaysStoppedAnimation(Color(0xFF00D2FF)))),
              const SizedBox(height: 30),
              _dailyInfo('Peak Hour', '2:00 PM'),
              const SizedBox(height: 18),
              _dailyInfo('Efficiency', '94.2%'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dailyInfo(String label, String value) {
    return Row(
      children: [
        Text(label, style: GoogleFonts.inter(color: Colors.white.withOpacity(0.70), fontSize: 14)),
        const Spacer(),
        Text(value, style: GoogleFonts.inter(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
      ],
    );
  }

  Widget _transactionReportTable() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Row(
              children: [
                Text('Detailed Transaction Report', style: GoogleFonts.manrope(fontSize: 23, fontWeight: FontWeight.w800, color: textDarkColor)),
                const Spacer(),
                _iconButton(Icons.search_rounded, () => showMessage('Search feature will be added later.')),
                const SizedBox(width: 8),
                _iconButton(Icons.filter_list_rounded, () => showMessage('Filter feature will be added later.')),
              ],
            ),
          ),
          Container(
            color: const Color(0xFFFAFCFF),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            child: Row(
              children: [
                _headerText('ID', flex: 1),
                _headerText('Customer', flex: 2),
                _headerText('Product', flex: 2),
                _headerText('Qty', flex: 1, center: true),
                _headerText('Total', flex: 1),
                _headerText('Status', flex: 1),
                _headerText('Date', flex: 2),
              ],
            ),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('orders').where('stationId', isEqualTo: stationId).orderBy('createdAt', descending: true).limit(20).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator());
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return Padding(padding: const EdgeInsets.all(40), child: Text('No transactions found', style: GoogleFonts.inter(color: textMutedColor)));
              return Column(
                children: docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final customer = data['customerName'] ?? 'Unknown';
                  final initials = _initials(customer);
                  final ts = data['createdAt'] as Timestamp?;
                  final date = ts != null ? '${ts.toDate().month}/${ts.toDate().day}/${ts.toDate().year} • ${_timeFormat(ts.toDate())}' : 'N/A';
                  return _transactionRow(
                    id: data['orderNumber'] ?? '#N/A',
                    customer: customer,
                    initials: initials,
                    product: data['productName'] ?? 'N/A',
                    quantity: (data['quantity'] ?? 0) as int,
                    total: '₱${(data['totalAmount'] ?? 0).toStringAsFixed(2)}',
                    status: data['paymentStatus'] ?? 'Pending',
                    date: date,
                  );
                }).toList(),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
            child: Row(
              children: [
                Text('Showing recent transactions', style: GoogleFonts.inter(fontSize: 12, color: textMutedColor, fontWeight: FontWeight.w600)),
                const Spacer(),
                TextButton(onPressed: null, child: const Text('Previous')),
                TextButton(onPressed: () => showMessage('Next page opened.'), child: const Text('Next')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _timeFormat(DateTime date) {
    int hour = date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    final ampm = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    return '$hour:$minute $ampm';
  }

  Widget _iconButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0xFFECEEF0),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(width: 42, height: 42, child: Icon(icon, color: const Color(0xFF5D6B82))),
      ),
    );
  }

  Widget _headerText(String text, {required int flex, bool center = false}) {
    return Expanded(
      flex: flex,
      child: Text(
        text.toUpperCase(),
        textAlign: center ? TextAlign.center : TextAlign.left,
        style: GoogleFonts.inter(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: const Color(0xFF5D6B82)),
      ),
    );
  }

  Widget _transactionRow({required String id, required String customer, required String initials, required String product, required int quantity, required String total, required String status, required String date}) {
    final isPaid = status == 'Paid';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEAF0F8)))),
      child: Row(
        children: [
          Expanded(flex: 1, child: Text(id, style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF5D6B82), fontWeight: FontWeight.w600))),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                CircleAvatar(radius: 17, backgroundColor: isPaid ? const Color(0xFFEAF2FF) : const Color(0xFFF1E3FF), child: Text(initials, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w800, color: isPaid ? const Color(0xFF0052D4) : const Color(0xFF7C3AED)))),
                const SizedBox(width: 12),
                Flexible(child: Text(customer, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF191C1E), fontWeight: FontWeight.w800))),
              ],
            ),
          ),
          Expanded(flex: 2, child: Text(product, style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF334155)))),
          Expanded(flex: 1, child: Text(quantity.toString(), textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF191C1E), fontWeight: FontWeight.w800))),
          Expanded(flex: 1, child: Text(total, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF191C1E), fontWeight: FontWeight.w800))),
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: isPaid ? const Color(0xFFE9FBEF) : const Color(0xFFFFF4D8), borderRadius: BorderRadius.circular(20)),
                child: Text(status.toUpperCase(), style: GoogleFonts.inter(fontSize: 10, letterSpacing: 0.5, fontWeight: FontWeight.w800, color: isPaid ? Colors.green.shade700 : Colors.orange.shade800)),
              ),
            ),
          ),
          Expanded(flex: 2, child: Text(date, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF5D6B82)))),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.94),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: const Color(0xFFEAF0F8)),
      boxShadow: [BoxShadow(color: const Color(0xFF0052D4).withOpacity(0.06), blurRadius: 28, offset: const Offset(0, 14))],
    );
  }
}
