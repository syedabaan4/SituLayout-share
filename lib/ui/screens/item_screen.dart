import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../core/types.dart';
import '../adaptive/controls.dart';
import '../adaptive/section.dart';
import 'menu_photo.dart';
import 'rating.dart';

class ItemScreen extends StatelessWidget {
  const ItemScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    return a.adapt.mode == LayoutMode.essential && a.adapt.enlargement
        ? const EssentialItem()
        : const StandardItem();
  }
}

class StandardItem extends StatelessWidget {
  const StandardItem({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    final item = a.selected;
    final full = a.adapt.mode == LayoutMode.full || !a.adapt.enlargement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MenuPhoto(item: item, height: full ? 240 : 180, radius: 24),
        const SizedBox(height: 24),
        Text(
          item.category,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Text(item.name, style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 8),
        Text(
          '\$${item.price.toStringAsFixed(2)}',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Rating(value: item.rating),
        const SizedBox(height: 20),
        Text(item.description, style: const TextStyle(height: 1.5)),
        if (full) ...[
          const SizedBox(height: 24),
          SurfaceSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Portion', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'One size available',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Regular',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text('\$${item.price.toStringAsFixed(2)}'),
                    const SizedBox(width: 12),
                    const Icon(Icons.check_circle),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class EssentialItem extends StatelessWidget {
  const EssentialItem({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MenuPhoto(item: a.selected, height: 180, radius: 20),
        const SizedBox(height: 20),
        Text(a.selected.name, style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 12),
        Text(
          '\$${a.selected.price.toStringAsFixed(2)}',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Text(a.selected.description),
        const SizedBox(height: 24),
        AdaptiveButton(
          id: 'item.back',
          label: 'Back to menu',
          height: 80,
          onPressed: () => a.enter(AppPage.menu),
        ),
      ],
    );
  }
}
