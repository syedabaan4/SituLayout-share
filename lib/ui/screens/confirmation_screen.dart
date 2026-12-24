import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../data/menu.dart';
import '../adaptive/controls.dart';
import '../adaptive/section.dart';
import '../app_theme.dart';
import 'menu_photo.dart';

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    final palette = Theme.of(context).extension<AppPalette>()!;
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: palette.control,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 56,
              color: a.tokens.highContrast ? palette.ink : palette.success,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Order placed',
          textAlign: TextAlign.center,
          style: type.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Order #${a.cart.orderNumber}',
          textAlign: TextAlign.center,
          style: type.bodySmall,
        ),
        const SizedBox(height: 24),
        SurfaceSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in a.cart.lines.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      MenuPhoto(item: itemById(e.key), height: 56, width: 56),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${e.value} × ${itemById(e.key).name}',
                          style: type.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              Text('Note: ${a.cart.note.isEmpty ? 'None' : a.cart.note}'),
              const SizedBox(height: 12),
              Text(
                '${a.cart.address} · ${a.cart.payment}',
                style: type.bodySmall,
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Total \$${a.cart.total.toStringAsFixed(2)}',
                style: type.titleLarge,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        AdaptiveButton(
          id: 'confirmation.undo',
          label: 'Undo order (${a.undoRemaining} s)',
          onPressed: a.undoRemaining > 0 ? a.undoOrder : null,
        ),
      ],
    );
  }
}
