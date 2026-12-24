import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../core/types.dart';
import '../adaptive/controls.dart';

/// Independent, explicit choices; a selection never changes the other setting.
class CartPreferences extends StatelessWidget {
  const CartPreferences({super.key});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    final simplified = a.adapt.mode != LayoutMode.full && a.adapt.enlargement;
    Widget address(String value) => AdaptiveChip(
      id: 'cart.address.$value',
      label: value,
      selected: a.cart.address == value,
      onPressed: () {
        if (a.cart.address != value) a.cart.changeAddress();
      },
    );
    Widget payment(String value) => AdaptiveChip(
      id: 'cart.payment.$value',
      label: value,
      selected: a.cart.payment == value,
      onPressed: () {
        if (a.cart.payment != value) a.cart.changePayment();
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Delivery',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text('Deliver to: ${a.cart.address}'),
        const SizedBox(height: 12),
        if (simplified)
          Row(
            children: [
              Expanded(child: address('Home')),
              const SizedBox(width: 12),
              Expanded(child: address('Office')),
            ],
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [address('Home'), address('Office')],
          ),
        const SizedBox(height: 24),
        const Text(
          'Payment',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text('Pay: ${a.cart.payment}'),
        const SizedBox(height: 12),
        if (simplified) ...[
          payment('Cash on Delivery'),
          const SizedBox(height: 12),
          payment('Card'),
        ] else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [payment('Cash on Delivery'), payment('Card')],
          ),
      ],
    );
  }
}
