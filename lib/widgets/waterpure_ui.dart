import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WpColors {
  static const primary = Color(0xFF0052D4);
  static const cyan = Color(0xFF00BFE8);
  static const bg = Color(0xFFF7F9FB);
  static const text = Color(0xFF191C1E);
  static const muted = Color(0xFF5D6B82);
  static const border = Color(0xFFEAF0F8);
  static const danger = Color(0xFFBA1A1A);
  static const success = Color(0xFF0A8754);
  static const warning = Color(0xFFB26A00);
}

class WpIcons {
  static const dashboard = Icons.dashboard_outlined;
  static const clients = Icons.storefront_outlined;
  static const users = Icons.group_outlined;
  static const modules = Icons.tune_outlined;
  static const subscriptions = Icons.payments_outlined;
  static const reports = Icons.bar_chart_outlined;
  static const stocks = Icons.inventory_2_outlined;
  static const sale = Icons.shopping_cart_outlined;
  static const confirmPayment = Icons.fact_check_outlined;
  static const receipt = Icons.receipt_long_outlined;
  static const order = Icons.local_drink_outlined;
  static const track = Icons.local_shipping_outlined;
  static const profile = Icons.person_outline;
  static const logout = Icons.logout_rounded;
  static const water = Icons.water_drop_outlined;
}

TextStyle wpTitle([double size = 26]) => GoogleFonts.manrope(fontSize: size, fontWeight: FontWeight.w900, color: WpColors.text);
TextStyle wpSub([double size = 14]) => GoogleFonts.inter(fontSize: size, color: WpColors.muted, fontWeight: FontWeight.w500);
TextStyle wpLabel([double size = 12]) => GoogleFonts.inter(fontSize: size, color: WpColors.muted, fontWeight: FontWeight.w900, letterSpacing: 1.2);

class WpCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const WpCard({super.key, required this.child, this.padding = const EdgeInsets.all(22), this.onTap});
  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: WpColors.border),
        boxShadow: [BoxShadow(color: WpColors.primary.withOpacity(.05), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(24), onTap: onTap, child: card));
  }
}

class WpStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? sub;
  final Color accent;
  const WpStatCard({super.key, required this.icon, required this.label, required this.value, this.sub, this.accent = WpColors.primary});
  @override
  Widget build(BuildContext context) {
    return WpCard(
      child: Stack(children: [
        Positioned(right: -10, bottom: -18, child: Icon(icon, size: 76, color: accent.withOpacity(.07))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(icon, color: accent, size: 22), const SizedBox(width: 8), Expanded(child: Text(label.toUpperCase(), style: wpLabel(11)))]),
          const SizedBox(height: 16),
          Text(value, style: wpTitle(28).copyWith(color: accent)),
          if (sub != null) ...[const SizedBox(height: 6), Text(sub!, style: wpSub(12))],
        ]),
      ]),
    );
  }
}

class WpStatusPill extends StatelessWidget {
  final String text;
  final Color color;
  const WpStatusPill(this.text, {super.key, this.color = WpColors.primary});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(16)),
      child: Text(text, style: GoogleFonts.inter(fontSize: 11, color: color, fontWeight: FontWeight.w900)),
    );
  }
}

class WpPrimaryButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onPressed;
  const WpPrimaryButton({super.key, required this.text, this.icon, this.onPressed});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [WpColors.primary, WpColors.cyan]), borderRadius: BorderRadius.circular(14)),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.check_rounded, size: 18),
        label: Text(text, style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ),
    );
  }
}

class WpNavItem {
  final String label;
  final IconData icon;
  final WidgetBuilder builder;
  const WpNavItem({required this.label, required this.icon, required this.builder});
}

class WpWebScaffold extends StatelessWidget {
  final String title;
  final String role;
  final int selectedIndex;
  final List<WpNavItem> items;
  final Widget child;
  const WpWebScaffold({super.key, required this.title, required this.role, required this.selectedIndex, required this.items, required this.child});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WpColors.bg,
      body: Row(children: [
        Container(
          width: 250,
          color: Colors.white,
          child: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.all(22),
              child: Row(children: [
                Container(height: 42, width: 42, decoration: BoxDecoration(gradient: const LinearGradient(colors: [WpColors.primary, WpColors.cyan]), borderRadius: BorderRadius.circular(12)), child: const Icon(WpIcons.water, color: Colors.white)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('WaterPure', style: wpTitle(22).copyWith(color: WpColors.primary)),
                  Text(role.toUpperCase(), style: wpLabel(10)),
                ])),
              ]),
            ),
            const Divider(height: 1),
            Expanded(child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 14),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final active = selectedIndex == index;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Material(color: active ? WpColors.primary.withOpacity(.10) : Colors.transparent, borderRadius: BorderRadius.circular(14), child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: active ? null : () => Navigator.pushReplacement(context, MaterialPageRoute(builder: item.builder)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(children: [Icon(item.icon, color: active ? WpColors.primary : WpColors.muted), const SizedBox(width: 12), Expanded(child: Text(item.label, style: GoogleFonts.inter(fontWeight: active ? FontWeight.w900 : FontWeight.w600, color: active ? WpColors.primary : WpColors.muted)))]),
                    ),
                  )),
                );
              },
            )),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(onPressed: () => Navigator.popUntil(context, (r) => r.isFirst), icon: const Icon(WpIcons.logout), label: const Text('Sign Out'), style: OutlinedButton.styleFrom(foregroundColor: WpColors.danger, side: const BorderSide(color: WpColors.danger))),
            ),
          ])),
        ),
        Expanded(child: SafeArea(child: Column(children: [
          Container(height: 72, padding: const EdgeInsets.symmetric(horizontal: 28), decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: WpColors.border))), child: Row(children: [
            Expanded(child: Text(title, style: wpTitle(24))),
            const Icon(Icons.notifications_none_rounded, color: WpColors.muted), const SizedBox(width: 20),
            CircleAvatar(backgroundColor: WpColors.primary, child: Text(role.substring(0,1), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          ])),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(28), child: child)),
        ]))),
      ]),
    );
  }
}

Widget emptyState(String text) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Text(text, style: wpSub(16))));
String peso(num n) => '₱${n.toStringAsFixed(2)}';
num asNum(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
String asStr(dynamic v, [String fallback = '']) => v == null || '$v'.isEmpty ? fallback : '$v';
