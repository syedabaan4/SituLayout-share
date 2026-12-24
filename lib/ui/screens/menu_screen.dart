import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../core/types.dart';
import '../../data/menu.dart';
import '../adaptive/controls.dart';
import 'food_card.dart';
import 'menu_photo.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      context.watch<AppModel>().adapt.mode == LayoutMode.essential &&
          context.watch<AppModel>().adapt.enlargement
      ? const EssentialMenu()
      : const StandardMenu();
}

List<MenuItem> visibleItems(AppModel a) {
  final curated =
      a.adapt.mode != LayoutMode.full && a.adapt.curation && !a.showAll;
  var items = curated
      ? a.featured
            .take(a.adapt.mode == LayoutMode.essential ? 2 : 4)
            .map(itemById)
            .toList()
      : menuItems.toList();
  // Essential has no filter controls, so hidden filters can never trap the user.
  if (a.adapt.mode == LayoutMode.essential && a.adapt.enlargement) return items;
  items = items
      .where(
        (i) =>
            (a.category == 'All' || i.category == a.category) &&
            (a.adapt.mode != LayoutMode.full && a.adapt.enlargement ||
                i.name.toLowerCase().contains(a.search.toLowerCase())),
      )
      .toList();

  return items;
}

class StandardMenu extends StatelessWidget {
  const StandardMenu({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    final full = a.adapt.mode == LayoutMode.full || !a.adapt.enlargement;
    final items = visibleItems(a);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Something\ndelicious.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Find your next favourite.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
        if (full) ...[
          TextFormField(
            initialValue: a.search,
            decoration: const InputDecoration(
              labelText: 'Search menu',
              prefixIcon: Icon(Icons.search),
            ),
            onTap: () => a.taps.hit('menu.search'),
            onChanged: (s) {
              a.search = s;
              a.changed();
            },
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in ['All', 'Mains', 'Sides', 'Drinks', 'Desserts'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: AdaptiveChip(
                      id: 'menu.category.$c',
                      label: c,
                      selected: a.category == c,
                      onPressed: () {
                        a.category = c;
                        a.changed();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ] else
          AdaptiveButton(
            id: 'menu.category',
            label: 'Category ▾ ${a.category}',
            onPressed: () async {
              final c = await adaptiveSelect(
                context,
                'menu.category',
                'Category',
                {
                  for (final c in [
                    'All',
                    'Mains',
                    'Sides',
                    'Drinks',
                    'Desserts',
                  ])
                    c: c,
                },
              );
              if (c != null) {
                a.category = c;
                a.showAll = true;
                a.changed();
              }
            },
          ),
        const SizedBox(height: 20),
        Text('Explore the menu', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent:
                290 * MediaQuery.textScalerOf(context).scale(16) / 16,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: items.length,
          itemBuilder: (ctx, i) => FoodCard(item: items[i]),
        ),
        if (a.adapt.mode != LayoutMode.full && a.adapt.curation && !a.showAll)
          AdaptiveButton(
            id: 'menu.show_all',
            label: 'Show all items',
            onPressed: () {
              a.showAll = true;
              a.changed();
            },
          ),
      ],
    );
  }
}

class EssentialMenu extends StatelessWidget {
  const EssentialMenu({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Choose a meal',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 24),
        for (final item in visibleItems(a))
          AdaptiveListTile(
            id: 'menu.card.${item.id}',
            label: '${item.name}\n\$${item.price.toStringAsFixed(2)}',
            height: 96,
            onPressed: () => a.openItem(item),
            child: Row(
              children: [
                MenuPhoto(item: item, width: 64, height: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('\$${item.price.toStringAsFixed(2)}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (a.adapt.curation && !a.showAll)
          AdaptiveButton(
            id: 'menu.more',
            label: 'More items',
            onPressed: () {
              a.showAll = true;
              a.changed();
            },
          ),
      ],
    );
  }
}
