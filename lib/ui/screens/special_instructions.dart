import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../../core/types.dart';
import '../adaptive/controls.dart';

/// Free text in every mode: no task-specific wording or suggested answers.
class SpecialInstructions extends StatelessWidget {
  const SpecialInstructions({super.key});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    final simplified = a.adapt.mode != LayoutMode.full && a.adapt.enlargement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Special instructions',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Let us know about allergies or anything we should keep in mind.',
        ),
        const SizedBox(height: 16),
        if (simplified) ...[
          if (a.cart.note.isNotEmpty) ...[
            Text('Note: ${a.cart.note}'),
            const SizedBox(height: 12),
          ],
          AdaptiveButton(
            id: 'cart.note.edit',
            label: a.cart.note.isEmpty
                ? 'Add instructions'
                : 'Edit instructions',
            onPressed: () => _openEditor(context),
          ),
          const SizedBox(height: 8),
          const Text(
            'Write your own note. Changes save as you type.',
            style: TextStyle(fontSize: 14),
          ),
        ] else
          const InstructionsField(),
      ],
    );
  }
}

class InstructionsField extends StatelessWidget {
  const InstructionsField({super.key, this.autofocus = false});
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>();
    return TextField(
      key: const ValueKey('cart.instructions.field'),
      controller: a.noteController,
      autofocus: autofocus,
      minLines: 3,
      maxLines: 5,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        labelText: 'Instructions',
        hintText: 'Write your instructions here',
        alignLabelWithHint: true,
      ),
      onTap: () => a.taps.hit('cart.note.text'),
    );
  }
}

Future<void> _openEditor(BuildContext context) async {
  final a = context.read<AppModel>();
  final theme = Theme.of(context);
  final media = MediaQuery.of(context);
  // Keep enlarged text/high contrast in the route, even if the page adapts.
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Theme(
      data: theme,
      child: MediaQuery(
        data: media.copyWith(viewInsets: MediaQuery.viewInsetsOf(ctx)),
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: media.size.height * .88),
            child: Padding(
              padding: EdgeInsets.all(a.tokens.spacing),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Instructions',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  const Flexible(
                    child: SingleChildScrollView(
                      child: InstructionsField(autofocus: true),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AdaptiveButton(
                    id: 'cart.note.done',
                    label: 'Done',
                    primary: true,
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
