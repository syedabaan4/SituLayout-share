import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../data/menu.dart';
import '../adaptive/card.dart';
import 'menu_photo.dart';
import 'rating.dart';

class FoodCard extends StatelessWidget {
  const FoodCard({super.key, required this.item});
  final MenuItem item;
  @override
  Widget build(BuildContext context) {
    final a = context.read<AppModel>();
    return AdaptiveCard(
      id: 'menu.card.${item.id}',
      label: '${item.name}, \$${item.price.toStringAsFixed(2)}, view item',
      onPressed: () => a.openItem(item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MenuPhoto(item: item, height: double.infinity, radius: 0),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.add, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${item.price.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Rating(value: item.rating),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
