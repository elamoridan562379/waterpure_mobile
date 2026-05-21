import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'customer_confirm_payment_screen.dart';
import 'customer_dashboard.dart';
import 'customer_profile_screen.dart';
import 'customer_track_delivery_screen.dart';

class CustomerPlaceOrderScreen extends StatefulWidget {
  const CustomerPlaceOrderScreen({super.key});

  @override
  State<CustomerPlaceOrderScreen> createState() => _CustomerPlaceOrderScreenState();
}

class _CustomerPlaceOrderScreenState extends State<CustomerPlaceOrderScreen> {
  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color darkBlue = Color(0xFF003DA2);
  static const Color cyanBlue = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF7F9FB);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  final TextEditingController addressController = TextEditingController();

  String orderType = 'Delivery';
  bool isSubmitting = false;

  final Map<String, int> cart = {};

  int get totalItems => cart.values.fold(0, (sum, qty) => sum + qty);

  @override
  void initState() {
    super.initState();
    loadCustomerAddress();
  }

  Future<void> loadCustomerAddress() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = doc.data();
      final address = (data?['address'] ?? '').toString();
      if (mounted) {
        addressController.text = address.isEmpty ? 'Enter your delivery address' : address;
      }
    } catch (_) {
      if (mounted) {
        addressController.text = 'Enter your delivery address';
      }
    }
  }

  @override
  void dispose() {
    addressController.dispose();
    super.dispose();
  }

  void addProduct(String productId) {
    setState(() {
      cart[productId] = (cart[productId] ?? 0) + 1;
    });
  }

  void increaseQuantity(String productId) {
    setState(() {
      cart[productId] = (cart[productId] ?? 0) + 1;
    });
  }

  void decreaseQuantity(String productId) {
    final currentQty = cart[productId] ?? 0;
    if (currentQty <= 0) return;

    setState(() {
      if (currentQty == 1) {
        cart.remove(productId);
      } else {
        cart[productId] = currentQty - 1;
      }
    });
  }

  Future<void> submitOrder() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('Please login again before placing an order.');
      return;
    }

    if (totalItems == 0) {
      showMessage('Please add at least one product to your order.');
      return;
    }

    final address = addressController.text.trim();
    if (orderType == 'Delivery' && (address.isEmpty || address == 'Enter your delivery address')) {
      showMessage('Please enter your delivery address.');
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};
      final customerName = (userData['name'] ?? user.displayName ?? 'Customer').toString();
      final customerEmail = (userData['email'] ?? user.email ?? '').toString();
      final customerPhone = (userData['phone'] ?? '').toString();
      final orderNumber = 'WP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

      // GET ALL PRODUCTS (no status filter)
      final productsSnapshot = await FirebaseFirestore.instance
          .collection('products')
          .get();

      final items = <Map<String, dynamic>>[];
      double calculatedSubtotal = 0.0;
      int totalQty = 0;

      for (final productDoc in productsSnapshot.docs) {
        final productId = productDoc.id;
        final qty = cart[productId] ?? 0;

        if (qty > 0) {
          final productData = productDoc.data();
          final price = (productData['price'] ?? 0).toDouble();
          final lineTotal = price * qty;
          calculatedSubtotal += lineTotal;
          totalQty += qty;

          items.add({
            'productId': productId,
            'productName': productData['name'] ?? 'Unknown Product',
            'size': productData['size'] ?? 'Standard',
            'price': price,
            'quantity': qty,
            'lineTotal': lineTotal,
          });
        }
      }

      if (items.isEmpty) {
        showMessage('No products found in cart.');
        setState(() => isSubmitting = false);
        return;
      }

      final firstProduct = items.first;
      final calculatedDeliveryFee = orderType == 'Delivery' && totalItems > 0 ? 5 : 0;
      final totalAmount = calculatedSubtotal + calculatedDeliveryFee;

      await FirebaseFirestore.instance.collection('orders').add({
        'orderNumber': orderNumber,
        'customerId': user.uid,
        'customerName': customerName,
        'customerEmail': customerEmail,
        'customerPhone': customerPhone,
        'orderType': orderType,
        'deliveryAddress': orderType == 'Delivery' ? address : '',
        'items': items,
        'productName': firstProduct['productName'],
        'quantity': totalQty,
        'subtotal': calculatedSubtotal,
        'deliveryFee': calculatedDeliveryFee,
        'totalAmount': totalAmount,
        'paymentStatus': 'unpaid',
        'deliveryStatus': orderType == 'Delivery' ? 'pending' : 'pickup',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'address': address,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      setState(() {
        cart.clear();
        isSubmitting = false;
      });

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            icon: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 50),
            title: Text(
              'Order Submitted!',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(fontWeight: FontWeight.w900),
            ),
            content: Text(
              'Your order $orderNumber has been saved to the database.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: textMuted),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const CustomerConfirmPaymentScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(backgroundColor: primaryBlue, foregroundColor: Colors.white),
                child: const Text('Proceed to Payment'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      showMessage('Unable to submit order. Please try again.');
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void goHome() {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CustomerDashboard()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 190),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _pageTitle(),
                    const SizedBox(height: 24),
                    _productListFromFirestore(),
                    const SizedBox(height: 24),
                    _orderTypeSection(),
                    if (orderType == 'Delivery') ...[
                      const SizedBox(height: 18),
                      _deliveryAddressField(),
                    ],
                    const SizedBox(height: 20),
                    _cartDetails(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _orderSummary(),
          _bottomNavigation(),
        ],
      ),
    );
  }

  Widget _topBar() {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(color: primaryBlue.withOpacity(0.05), blurRadius: 14, offset: const Offset(0, 6)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.water_drop_outlined, color: primaryBlue, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Place Order',
              style: GoogleFonts.manrope(fontSize: 21, fontWeight: FontWeight.w900, color: primaryBlue),
            ),
          ),
          IconButton(
            onPressed: () => showMessage('No new notifications.'),
            icon: const Icon(Icons.notifications_none_rounded),
            color: textMuted,
          ),
        ],
      ),
    );
  }

  Widget _pageTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('NEW ORDER', style: GoogleFonts.inter(fontSize: 13, letterSpacing: 2, color: primaryBlue, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('Select Water Type', style: GoogleFonts.manrope(fontSize: 32, fontWeight: FontWeight.w900, color: textDark)),
      ],
    );
  }

  // Fetches all products (no status filter)
  Widget _productListFromFirestore() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 8),
                Text('Error loading products: ${snapshot.error}'),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Text('No products available'),
            ),
          );
        }

        final products = snapshot.data!.docs;

        return Column(
          children: products.map((doc) {
            final productData = doc.data() as Map<String, dynamic>;
            final productId = doc.id;
            final quantity = cart[productId] ?? 0;
            final selected = quantity > 0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _ProductCard(
                productId: productId,
                name: productData['name'] ?? 'Unknown Product',
                size: productData['size'] ?? 'Standard',
                price: (productData['price'] ?? 0).toDouble(),
                icon: _getIconForProduct(productData['name'] ?? ''),
                selected: selected,
                quantity: quantity,
                onAdd: () => addProduct(productId),
                onIncrease: () => increaseQuantity(productId),
                onDecrease: () => decreaseQuantity(productId),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  IconData _getIconForProduct(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('mineral')) {
      return Icons.water_drop_outlined;
    } else if (lowerName.contains('alkaline')) {
      return Icons.science_outlined;
    } else {
      return Icons.local_drink_outlined;
    }
  }

  Widget _orderTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Order Type', style: GoogleFonts.manrope(fontSize: 26, fontWeight: FontWeight.w800, color: textDark)),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _OrderTypeCard(
                icon: Icons.storefront_outlined,
                title: 'Pickup',
                selected: orderType == 'Pickup',
                onTap: () => setState(() => orderType = 'Pickup'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _OrderTypeCard(
                icon: Icons.local_shipping_outlined,
                title: 'Delivery',
                selected: orderType == 'Delivery',
                onTap: () => setState(() => orderType = 'Delivery'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _deliveryAddressField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('DELIVERY ADDRESS', style: GoogleFonts.inter(fontSize: 12, letterSpacing: 1.3, color: textMuted, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        TextField(
          controller: addressController,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.location_on_outlined, color: textMuted),
            filled: true,
            fillColor: const Color(0xFFF2F6FB),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFD8E1EF))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFD8E1EF))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: primaryBlue, width: 1.5)),
          ),
        ),
      ],
    );
  }

  Widget _cartDetails() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .snapshots(),  // No status filter
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFEAF0F8)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cart Items', style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)),
                const SizedBox(height: 12),
                Text('Loading cart...', style: GoogleFonts.inter(color: textMuted)),
              ],
            ),
          );
        }

        final products = snapshot.data!.docs;
        final cartItems = <Map<String, dynamic>>[];
        double calculatedSubtotal = 0.0;

        for (final doc in products) {
          final productId = doc.id;
          final qty = cart[productId] ?? 0;
          if (qty > 0) {
            final productData = doc.data() as Map<String, dynamic>;
            final price = (productData['price'] ?? 0).toDouble();
            final lineTotal = price * qty;
            calculatedSubtotal += lineTotal;
            cartItems.add({
              'name': productData['name'] ?? 'Unknown',
              'qty': qty,
              'price': price,
              'lineTotal': lineTotal,
            });
          }
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFEAF0F8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cart Items', style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)),
              const SizedBox(height: 12),
              if (cartItems.isEmpty)
                Text('No products added yet.', style: GoogleFonts.inter(color: textMuted))
              else
                ...cartItems.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item['name']} x${item['qty']}',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '₱${(item['lineTotal'] as double).toStringAsFixed(2)}',
                          style: GoogleFonts.inter(fontWeight: FontWeight.w900, color: primaryBlue),
                        ),
                      ],
                    ),
                  );
                }),
              if (cartItems.isNotEmpty) ...[
                const Divider(height: 20),
                Row(
                  children: [
                    const Text('Subtotal:', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text('₱${calculatedSubtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _orderSummary() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .snapshots(),  // No status filter
      builder: (context, snapshot) {
        double calculatedSubtotal = 0.0;

        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            final productId = doc.id;
            final qty = cart[productId] ?? 0;
            if (qty > 0) {
              final productData = doc.data() as Map<String, dynamic>;
              final price = (productData['price'] ?? 0).toDouble();
              calculatedSubtotal += price * qty;
            }
          }
        }

        final calculatedDeliveryFee = (orderType == 'Delivery' && totalItems > 0) ? 5 : 0;
        final totalAmount = calculatedSubtotal + calculatedDeliveryFee;

        return Container(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(34), topRight: Radius.circular(34)),
            boxShadow: [
              BoxShadow(color: primaryBlue.withOpacity(0.12), blurRadius: 28, offset: const Offset(0, -10)),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Order Total', style: GoogleFonts.inter(fontSize: 16, color: textMuted, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 8),
                      Text('₱ ${totalAmount.toStringAsFixed(2)}', style: GoogleFonts.manrope(fontSize: 34, fontWeight: FontWeight.w900, color: primaryBlue)),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$totalItems ${totalItems == 1 ? 'Item' : 'Items'}', style: GoogleFonts.inter(fontSize: 16, color: textDark, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text(calculatedDeliveryFee > 0 ? '+ ₱ ${calculatedDeliveryFee.toStringAsFixed(2)} Fee' : 'No delivery fee', style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF006875), fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [primaryBlue, cyanBlue]),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(color: primaryBlue.withOpacity(0.22), blurRadius: 18, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: isSubmitting ? null : submitOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      disabledBackgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    child: isSubmitting
                        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Submit Order', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w900)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bottomNavigation() {
    return Container(
      height: 78,
      padding: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _BottomNavItem(icon: Icons.home_outlined, label: 'Home', active: false, onTap: goHome),
          _BottomNavItem(icon: Icons.local_drink_outlined, label: 'Order', active: true, onTap: () {}),
          _BottomNavItem(icon: Icons.payments_outlined, label: 'Payment', active: false, onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CustomerConfirmPaymentScreen()))),
          _BottomNavItem(icon: Icons.local_shipping_outlined, label: 'Track', active: false, onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CustomerTrackDeliveryScreen()))),
          _BottomNavItem(icon: Icons.person_outline, label: 'Profile', active: false, onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CustomerProfileScreen()))),
        ],
      ),
    );
  }
}

// ==================== CUSTOM WIDGETS ====================

class _ProductCard extends StatelessWidget {
  final String productId;
  final String name;
  final String size;
  final double price;
  final IconData icon;
  final bool selected;
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  const _ProductCard({
    required this.productId,
    required this.name,
    required this.size,
    required this.price,
    required this.icon,
    required this.selected,
    required this.quantity,
    required this.onAdd,
    required this.onIncrease,
    required this.onDecrease,
  });

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onAdd,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: selected ? primaryBlue : const Color(0xFFEAF0F8), width: selected ? 2.2 : 1),
          boxShadow: [
            BoxShadow(color: primaryBlue.withOpacity(selected ? 0.10 : 0.04), blurRadius: 20, offset: const Offset(0, 10)),
          ],
        ),
        child: Stack(
          children: [
            Positioned(right: -20, bottom: -24, child: Icon(icon, size: 110, color: primaryBlue.withOpacity(selected ? 0.07 : 0.04))),
            Row(
              children: [
                Container(
                  height: 92,
                  width: 92,
                  decoration: BoxDecoration(color: selected ? const Color(0xFFEAF2FF) : const Color(0xFFF2F6FB), borderRadius: BorderRadius.circular(22)),
                  child: Icon(icon, size: 42, color: selected ? primaryBlue : Colors.blueGrey),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Text(name, style: GoogleFonts.manrope(fontSize: 23, fontWeight: FontWeight.w900, color: textDark))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: const Color(0xFFE9FBEF), borderRadius: BorderRadius.circular(18)),
                            child: Text('IN STOCK', style: GoogleFonts.inter(fontSize: 11, color: Colors.green.shade700, fontWeight: FontWeight.w900)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(size, style: GoogleFonts.inter(fontSize: 18, color: textMuted, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Text('₱ ${price.toStringAsFixed(2)}', style: GoogleFonts.manrope(fontSize: 22, color: selected ? primaryBlue : textDark, fontWeight: FontWeight.w900)),
                          const Spacer(),
                          if (selected)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              decoration: BoxDecoration(color: const Color(0xFFECEEF0), borderRadius: BorderRadius.circular(28)),
                              child: Row(
                                children: [
                                  _QtyButton(icon: Icons.remove_rounded, onTap: onDecrease, filled: false),
                                  const SizedBox(width: 12),
                                  Text(quantity.toString(), style: GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.w800)),
                                  const SizedBox(width: 12),
                                  _QtyButton(icon: Icons.add_rounded, onTap: onIncrease, filled: true),
                                ],
                              ),
                            )
                          else
                            OutlinedButton(
                              onPressed: onAdd,
                              style: OutlinedButton.styleFrom(foregroundColor: primaryBlue, side: const BorderSide(color: primaryBlue), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
                              child: Text('Add', style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  const _QtyButton({required this.icon, required this.onTap, required this.filled});

  static const Color primaryBlue = Color(0xFF0052D4);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 34,
        width: 34,
        decoration: BoxDecoration(color: filled ? primaryBlue : Colors.white, shape: BoxShape.circle),
        child: Icon(icon, color: filled ? Colors.white : Colors.blueGrey, size: 20),
      ),
    );
  }
}

class _OrderTypeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _OrderTypeCard({required this.icon, required this.title, required this.selected, required this.onTap});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textDark = Color(0xFF191C1E);
  static const Color textMuted = Color(0xFF5D6B82);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: selected ? primaryBlue : const Color(0xFFD8E1EF), width: selected ? 2 : 1)),
        child: Column(
          children: [
            Icon(icon, color: selected ? primaryBlue : textMuted, size: 32),
            const SizedBox(height: 10),
            Text(title, style: GoogleFonts.inter(fontSize: 15, color: selected ? primaryBlue : textDark, fontWeight: FontWeight.w900)),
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

  const _BottomNavItem({required this.icon, required this.label, required this.active, required this.onTap});

  static const Color primaryBlue = Color(0xFF0052D4);
  static const Color textMuted = Color(0xFF9AA8BA);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? primaryBlue : textMuted, size: 28),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: active ? FontWeight.w900 : FontWeight.w600, color: active ? primaryBlue : textMuted)),
            const SizedBox(height: 3),
            Container(width: 5, height: 5, decoration: BoxDecoration(color: active ? primaryBlue : Colors.transparent, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }
}
