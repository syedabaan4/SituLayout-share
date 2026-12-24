import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../data/menu.dart';
import '../adaptive/controls.dart';
import 'menu_photo.dart';

class CartLines extends StatelessWidget {
  const CartLines({super.key, this.giant = false});
  final bool giant;
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a.cart.lines.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('Your cart is empty. Choose a meal to get started.'),
          ),
        for (final e in a.cart.lines.entries) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MenuPhoto(item: itemById(e.key), width: 72, height: 72),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemById(e.key).name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '\$${itemById(e.key).price.toStringAsFixed(2)} each',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AdaptiveStepperButton(
                id: 'cart.qty.minus.${e.key}',
                label: e.value == 1 ? 'Remove' : '−',
                icon: e.value == 1 ? Icons.delete_outline : null,
                semanticLabel: e.value == 1
                    ? 'Remove ${itemById(e.key).name}'
                    : 'Decrease ${itemById(e.key).name} quantity',
                onPressed: () => a.cart.quantity(e.key, e.value - 1),
              ),
              Text(
                '${e.value}',
                style: TextStyle(
                  fontSize: giant ? 36 : 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              AdaptiveStepperButton(
                id: 'cart.qty.plus.${e.key}',
                label: '+',
                semanticLabel: 'Increase ${itemById(e.key).name} quantity',
                onPressed: () => a.cart.quantity(e.key, e.value + 1),
              ),
              Text(
                '\$${(itemById(e.key).price * e.value).toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (giant) ...[
            const SizedBox(height: 12),
            AdaptiveButton(
              id: 'cart.remove.${e.key}',
              label: 'Remove',
              onPressed: () => a.cart.quantity(e.key, 0),
            ),
          ],
          if (e.key != a.cart.lines.keys.last) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 20),
          ],
        ],
      ],
    );
  }
}
