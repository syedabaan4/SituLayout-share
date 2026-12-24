import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../core/types.dart';
import 'controls.dart';

class PrimaryAction extends StatelessWidget {
  const PrimaryAction({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>(), mode = a.adapt.mode;
    final id = [
      'menu.cart',
      'item.add',
      'cart.place_order',
      'confirmation.done',
    ][a.page.index];
    final label = [
      '${mode == LayoutMode.essential ? 'Cart' : 'View cart'} (${a.cart.count}) • \$${a.cart.total.toStringAsFixed(2)}',
      'Add to order · \$${a.selected.price.toStringAsFixed(2)}',
      'Place order',
      'Done',
    ][a.page.index];
    void activate() {
      switch (a.page) {
        case AppPage.menu:
          a.enter(AppPage.cart);
        case AppPage.item:
          a.addItem();
          final messenger = ScaffoldMessenger.of(context);
          messenger.clearSnackBars();
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Added to your order'),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );
        case AppPage.cart:
          a.placeOrder();
        case AppPage.confirmation:
          a.done();
      }
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(a.tokens.spacing, 8, a.tokens.spacing, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (a.page == AppPage.cart) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '\$${a.cart.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            AdaptiveButton(
              id: id,
              label: label,
              primary: true,
              height: !a.adapt.enlargement
                  ? 48
                  : mode == LayoutMode.essential
                  ? 88
                  : mode == LayoutMode.reduced
                  ? 64
                  : 48,
              onPressed: a.page == AppPage.cart && a.cart.lines.isEmpty
                  ? null
                  : activate,
            ),
          ],
        ),
      ),
    );
  }
}
