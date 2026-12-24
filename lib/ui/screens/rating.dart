import 'package:flutter/material.dart';

class Rating extends StatelessWidget {
  const Rating({super.key, required this.value});
  final double value;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Rating $value',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16),
        const SizedBox(width: 4),
        Text('$value', style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}
