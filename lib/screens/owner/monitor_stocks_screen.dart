import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../auth/login_screen.dart';
import 'owner_dashboard.dart';
import 'manage_subscription_screen.dart';
import 'view_reports_screen.dart';

class MonitorStocksScreen extends StatefulWidget {
  const MonitorStocksScreen({super.key});

  @override
  State<MonitorStocksScreen> createState() => _MonitorStocksScreenState();
}

class _MonitorStocksScreenState extends State<MonitorStocksScreen> {
  static const Color primaryBlueColor = Color(0xFF0052D4);
  static const Color darkBlueColor = Color(0xFF003DA2);
  static const Color cyanBlueColor = Color(0xFF00D2FF);
  static const Color bgColor = Color(0xFFF7F9FB);
  static const Color textDarkColor = Color(0xFF191C1E);
  static const Color textMutedColor = Color(0xFF5D6B82);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController searchController = TextEditingController();

  String stationId = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStationId();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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

  Future<void> _addProduct(String name, String size, int quantity) async {
    try {
      await _firestore.collection('products').add({
        'name': name,
        'size': size,
        'quantity': quantity,
        'stationId': stationId,
        'status': _getStockStatus(quantity),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      showMessage('Product added successfully!');
    } catch (e) {
      showMessage('Error: $e');
    }
  }

  Future<void> _updateProductStock(String productId, int currentStock, int additionalStock) async {
    final newStock = currentStock + additionalStock;
    try {
      await _firestore.collection('products').doc(productId).update({
        'quantity': newStock,
        'status': _getStockStatus(newStock),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      showMessage('Stock updated successfully!');
    } catch (e) {
      showMessage('Error: $e');
    }
  }

  Future<void> _editProduct(String productId, String name, String size, int quantity) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'name': name,
        'size': size,
        'quantity': quantity,
        'status': _getStockStatus(quantity),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      showMessage('Product updated successfully!');
    } catch (e) {
      showMessage('Error: $e');
    }
  }

  String _getStockStatus(int quantity) {
    if (quantity <= 0) return 'Out';
    if (quantity <= 50) return 'Low';
    if (quantity <= 200) return 'Medium';
    return 'High';
  }

  String _getInitials(String name) {
    final words = name.trim().split(' ');
    if (words.isEmpty) return 'U';
    if (words.length == 1) return words[0][0].toUpperCase();
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  double _getCapacityValue(int quantity) {
    if (quantity >= 500) return 1.0;
    return quantity / 500;
  }

  Color _getStatusColor(String status) {
    if (status == 'High') return Colors.green;
    if (status == 'Medium') return Colors.orange;
    if (status == 'Low') return Colors.red;
    return Colors.blueGrey;
  }

  Color _getStatusBgColor(String status) {
    if (status == 'High') return const Color(0xFFE9FBEF);
    if (status == 'Medium') return const Color(0xFFFFF4D8);
    if (status == 'Low') return const Color(0xFFFFE4E8);
    return const Color(0xFFF1F5F9);
  }

  void _showAddStockDialog() {
    final productController = TextEditingController();
    final sizeController = TextEditingController();
    final quantityController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add New Product'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: productController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sizeController,
                  decoration: const InputDecoration(
                    labelText: 'Container Size',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Initial Quantity',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = productController.text.trim();
                final size = sizeController.text.trim();
                final quantity = int.tryParse(quantityController.text.trim());

                if (name.isEmpty || size.isEmpty || quantity == null) {
                  showMessage('Please fill all fields');
                  return;
                }

                _addProduct(name, size, quantity);
                Navigator.pop(context);
              },
              child: const Text('Add Product'),
            ),
          ],
        );
      },
    );
  }

  void _showUpdateStockDialog(String productId, String productName, int currentStock) {
    final quantityController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Update Stock: $productName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Current Stock: $currentStock'),
              const SizedBox(height: 12),
              TextField(
                controller: quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Additional Quantity',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final additional = int.tryParse(quantityController.text.trim());
                if (additional == null) {
                  showMessage('Enter valid quantity');
                  return;
                }
                _updateProductStock(productId, currentStock, additional);
                Navigator.pop(context);
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  void _showEditProductDialog(String productId, String currentName, String currentSize, int currentStock) {
    final nameController = TextEditingController(text: currentName);
    final sizeController = TextEditingController(text: currentSize);
    final stockController = TextEditingController(text: currentStock.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Product'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sizeController,
                  decoration: const InputDecoration(
                    labelText: 'Container Size',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stockController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Stock Quantity',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final size = sizeController.text.trim();
                final stock = int.tryParse(stockController.text.trim());

                if (name.isEmpty || size.isEmpty || stock == null) {
                  showMessage('Please fill all fields');
                  return;
                }

                _editProduct(productId, name, size, stock);
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _restockLowProducts() async {
    try {
      final querySnapshot = await _firestore
          .collection('products')
          .where('stationId', isEqualTo: stationId)
          .where('status', isEqualTo: 'Low')
          .get();

      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final currentStock = (data['quantity'] ?? 0) as int;
        await _firestore.collection('products').doc(doc.id).update({
          'quantity': currentStock + 100,
          'status': _getStockStatus(currentStock + 100),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      showMessage('Low stock products have been restocked!');
    } catch (e) {
      showMessage('Error restocking: $e');
    }
  }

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
                        _alertBanner(),
                        const SizedBox(height: 28),
                        _summaryCards(),
                        const SizedBox(height: 28),
                        _actionBar(),
                        const SizedBox(height: 20),
                        _stockTable(),
                        const SizedBox(height: 28),
                        _consumptionTrends(),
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

  Widget _sideBar() {
    return Container(
      width: 250,
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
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
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [primaryBlueColor, cyanBlueColor],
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
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WaterPure',
                    style: GoogleFonts.manrope(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: primaryBlueColor,
                    ),
                  ),
                  Text(
                    'OWNER DASHBOARD',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 42),
          _buildNavItem(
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
          _buildNavItem(
            icon: Icons.payments_outlined,
            label: 'Manage Subscription',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ManageSubscriptionScreen(),
                ),
              );
            },
          ),
          _buildNavItem(
            icon: Icons.insights_rounded,
            label: 'View Reports',
            active: false,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ViewReportsScreen()),
              );
            },
          ),
          _buildNavItem(
            icon: Icons.inventory_2_outlined,
            label: 'Monitor Stocks',
            active: true,
            onTap: () {},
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
                  const Icon(Icons.logout_rounded, color: textMutedColor),
                  const SizedBox(width: 12),
                  Text(
                    'Sign Out',
                    style: GoogleFonts.inter(
                      color: textMutedColor,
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

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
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
            boxShadow: active
                ? [
              BoxShadow(
                color: primaryBlueColor.withOpacity(0.22),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ]
                : [],
          ),
          child: Row(
            children: [
              Icon(icon, color: active ? Colors.white : const Color(0xFF5D6B82)),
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

  Widget _topBar() {
    return Container(
      height: 66,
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
            'Monitor Stocks',
            style: GoogleFonts.manrope(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: primaryBlueColor,
            ),
          ),
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'OWNER DASHBOARD',
              style: GoogleFonts.inter(
                fontSize: 10,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
                color: darkBlueColor,
              ),
            ),
          ),
          const Spacer(),
          const CircleAvatar(
            radius: 19,
            backgroundColor: Color(0xFF0052D4),
            child: Icon(Icons.person, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _alertBanner() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('products')
          .where('stationId', isEqualTo: stationId)
          .where('status', isEqualTo: 'Low')
          .snapshots(),
      builder: (context, snapshot) {
        final lowStockCount = snapshot.hasData ? snapshot.data!.docs.length : 0;

        if (lowStockCount == 0) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF1F3),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD6D6)),
          ),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE4E8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Low Stock Alert',
                      style: GoogleFonts.manrope(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.red.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$lowStockCount products are currently running low. Please restock soon.',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: _restockLowProducts,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Restock Now'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryCards() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('products')
          .where('stationId', isEqualTo: stationId)
          .snapshots(),
      builder: (context, snapshot) {
        int totalProducts = 0;
        int totalStock = 0;
        int lowStockCount = 0;

        if (snapshot.hasData) {
          totalProducts = snapshot.data!.docs.length;
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final quantity = (data['quantity'] ?? 0) as int;
            totalStock += quantity;
            if (data['status'] == 'Low') lowStockCount++;
          }
        }

        return Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Total Products',
                value: totalProducts.toString(),
                note: 'Items',
                icon: Icons.category_outlined,
                valueColor: primaryBlueColor,
              ),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: _buildSummaryCard(
                title: 'Total Stock',
                value: totalStock.toString(),
                note: 'Units',
                icon: Icons.water_drop_outlined,
                valueColor: textDarkColor,
              ),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: _buildSummaryCard(
                title: 'Low Stock',
                value: lowStockCount.toString(),
                note: 'Alerts',
                icon: Icons.trending_down_rounded,
                valueColor: Colors.orange,
                noteColor: Colors.orange,
                bottomBorder: lowStockCount > 0,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required String note,
    required IconData icon,
    required Color valueColor,
    Color? noteColor,
    bool bottomBorder = false,
  }) {
    return Container(
      height: 126,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: bottomBorder
            ? const Border(
          bottom: BorderSide(color: Colors.orange, width: 4),
        )
            : null,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0052D4).withOpacity(0.06),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            bottom: -18,
            child: Icon(
              icon,
              size: 82,
              color: valueColor.withOpacity(0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF5D6B82),
                ),
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    value,
                    style: GoogleFonts.manrope(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: valueColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      note,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: noteColor ?? const Color(0xFF8A9AB3),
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

  Widget _actionBar() {
    return Row(
      children: [
        ElevatedButton.icon(
          onPressed: _showAddStockDialog,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Product'),
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryBlueColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
        const Spacer(),
        SizedBox(
          width: 260,
          height: 50,
          child: TextField(
            controller: searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: 'Search products...',
              filled: true,
              fillColor: const Color(0xFFF2F6FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stockTable() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Container(
            color: const Color(0xFFFAFCFF),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
            child: Row(
              children: [
                _buildHeaderText('Product Name', flex: 2),
                _buildHeaderText('Container Size', flex: 2),
                _buildHeaderText('Quantity', flex: 1),
                _buildHeaderText('Status', flex: 1),
                _buildHeaderText('Last Updated', flex: 2),
                const SizedBox(width: 48),
              ],
            ),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('products')
                .where('stationId', isEqualTo: stationId)
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                );
              }

              var products = snapshot.data!.docs;

              if (searchController.text.isNotEmpty) {
                final query = searchController.text.toLowerCase();
                products = products.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  return name.contains(query);
                }).toList();
              }

              if (products.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(40),
                  child: Text(
                    'No products found',
                    style: GoogleFonts.inter(color: textMutedColor),
                  ),
                );
              }

              return Column(
                children: products.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = data['name'] ?? 'Unknown';
                  final size = data['size'] ?? 'N/A';
                  final quantity = (data['quantity'] ?? 0) as int;
                  final status = data['status'] ?? 'Medium';
                  final updatedAt = data['updatedAt'] as Timestamp?;
                  final lastUpdated = updatedAt != null
                      ? _formatDate(updatedAt.toDate())
                      : 'Just now';

                  return _StockRow(
                    productId: doc.id,
                    name: name,
                    initials: _getInitials(name),
                    size: size,
                    quantity: quantity,
                    status: status,
                    statusColor: _getStatusColor(status),
                    statusBgColor: _getStatusBgColor(status),
                    capacity: _getCapacityValue(quantity),
                    lastUpdated: lastUpdated,
                    onEdit: () => _showEditProductDialog(doc.id, name, size, quantity),
                    onUpdate: () => _showUpdateStockDialog(doc.id, name, quantity),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    return '${diff.inDays} days ago';
  }

  Widget _buildHeaderText(String text, {required int flex}) {
    return Expanded(
      flex: flex,
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 11,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF5D6B82),
        ),
      ),
    );
  }

  Widget _consumptionTrends() {
    final heights = [0.40, 0.65, 0.85, 0.55, 0.95, 0.70, 0.30];
    final days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

    return Container(
      height: 350,
      padding: const EdgeInsets.all(30),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Consumption Trends',
                style: GoogleFonts.manrope(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: textDarkColor,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F6FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Text(
                      'Last 7 Days',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textDarkColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 34),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(heights.length, (index) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: heights[index],
                              widthFactor: 1,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEAF2FF),
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(8),
                                    topRight: Radius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          days[index],
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            letterSpacing: 1.2,
                            color: textMutedColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFEAF0F8)),
      boxShadow: [
        BoxShadow(
          color: primaryBlueColor.withOpacity(0.06),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }
}

class _StockRow extends StatelessWidget {
  final String productId;
  final String name;
  final String initials;
  final String size;
  final int quantity;
  final String status;
  final Color statusColor;
  final Color statusBgColor;
  final double capacity;
  final String lastUpdated;
  final VoidCallback onEdit;
  final VoidCallback onUpdate;

  const _StockRow({
    required this.productId,
    required this.name,
    required this.initials,
    required this.size,
    required this.quantity,
    required this.status,
    required this.statusColor,
    required this.statusBgColor,
    required this.capacity,
    required this.lastUpdated,
    required this.onEdit,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final bool low = status == 'Low' || status == 'Out';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFEAF0F8)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: low ? const Color(0xFFFFE4E8) : const Color(0xFFEAF2FF),
                  child: Text(
                    initials,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w800,
                      color: low ? Colors.red : const Color(0xFF0052D4),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    name,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF191C1E),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              size,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF334155),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              quantity.toString(),
              style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF191C1E),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: statusBgColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status.toUpperCase(),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: statusColor,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              lastUpdated,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF5D6B82),
              ),
            ),
          ),
          SizedBox(
            width: 90,
            child: Row(
              children: [
                IconButton(
                  onPressed: onUpdate,
                  icon: const Icon(Icons.add_circle_outline, size: 22),
                  color: const Color(0xFF0052D4),
                ),
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
