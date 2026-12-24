import 'package:flutter/material.dart';
import '../../data/menu.dart';

/// Small bundled WebP files: no network loading and no duplicate spoken labels.
class MenuPhoto extends StatelessWidget {
  const MenuPhoto({
    super.key,
    required this.item,
    required this.height,
    this.width = double.infinity,
    this.radius = 16,
  });

  final MenuItem item;
  final double width, height, radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Image.asset(
      item.imageAsset,
      width: width,
      height: height,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    ),
  );
}
