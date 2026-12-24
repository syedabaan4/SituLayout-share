import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../core/types.dart';
import '../adaptive/controls.dart';
import '../adaptive/section.dart';
import 'cart_extras.dart';
import 'cart_lines.dart';
import 'cart_preferences.dart';
import 'special_instructions.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      context.watch<AppModel>().adapt.mode == LayoutMode.essential &&
          context.watch<AppModel>().adapt.enlargement
      ? const EssentialCart()
      : const StandardCart();
}

class StandardCart extends StatelessWidget {
  const StandardCart({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    final full = a.adapt.mode == LayoutMode.full || !a.adapt.enlargement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CartHeading(),
        const SurfaceSection(child: CartLines()),
        const SizedBox(height: 12),
        const AddMoreItems(),
        const SizedBox(height: 28),
        const SurfaceSection(child: SpecialInstructions()),
        const SizedBox(height: 28),
        const SurfaceSection(child: CartPreferences()),
        if (full) const CartExtras(),
        const SizedBox(height: 24),
        const CartSummary(),
      ],
    );
  }
}

class EssentialCart extends StatelessWidget {
  const EssentialCart({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CartHeading(),
        const SurfaceSection(child: CartLines(giant: true)),
        const SizedBox(height: 12),
        const AddMoreItems(),
        const SizedBox(height: 28),
        const SurfaceSection(child: SpecialInstructions()),
        const SizedBox(height: 28),
        const SurfaceSection(child: CartPreferences()),
        const SizedBox(height: 24),
        const CartSummary(),
      ],
    );
  }
}

class CartHeading extends StatelessWidget {
  const CartHeading({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Text(
      'Your order',
      style: Theme.of(context).textTheme.headlineMedium,
    ),
  );
}

class AddMoreItems extends StatelessWidget {
  const AddMoreItems({super.key});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: AdaptiveButton(
      id: 'cart.add_more',
      label: '+ Add more items',
      quiet: true,
      pill: true,
      onPressed: () => context.read<AppModel>().enter(AppPage.menu),
    ),
  );
}

class CartSummary extends StatelessWidget {
  const CartSummary({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    Widget row(String label, double value) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text('\$${value.toStringAsFixed(2)}'),
        ],
      ),
    );
    return SurfaceSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Order summary', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          row('Subtotal', a.cart.subtotal),
          if (a.cart.discount > 0) row('Promo discount', -a.cart.discount),
          if (a.cart.tip > 0) row('Tip', a.cart.tip),
        ],
      ),
    );
  }
}
