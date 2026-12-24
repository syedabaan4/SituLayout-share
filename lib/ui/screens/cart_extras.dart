import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../adaptive/controls.dart';

class CartExtras extends StatelessWidget {
  const CartExtras({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        TextField(
          controller: a.promoController,
          decoration: const InputDecoration(
            labelText: 'Promo code',
            helperText: 'Offline demo code: LOCAL10',
          ),
          onTap: () => a.taps.hit('cart.promo.text'),
        ),
        const SizedBox(height: 12),
        AdaptiveButton(
          id: 'cart.promo.apply',
          label: 'Apply promo',
          onPressed: () => a.cart.setPromo(a.promoController.text),
        ),
        if (a.cart.promo.isNotEmpty)
          Text(
            a.cart.discount > 0 ? '10% promo applied' : 'Code not recognised',
          ),
        const SizedBox(height: 16),
        const Text('Tip'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tip in [0, 10, 15])
              AdaptiveChip(
                id: 'cart.tip.$tip',
                label: tip == 0 ? 'None' : '$tip%',
                selected: a.cart.tipPercent == tip,
                onPressed: () => a.cart.setTip(tip),
              ),
          ],
        ),
      ],
    );
  }
}
