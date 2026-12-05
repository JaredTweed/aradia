import 'package:flutter/material.dart';

class AppBarActions extends StatelessWidget {
  final VoidCallback onSettingsPressed;

  const AppBarActions({super.key, required this.onSettingsPressed});

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
        style: IconButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
        ),
        onPressed: onSettingsPressed,
        tooltip: 'Settings',
        icon: const Icon(Icons.settings_outlined),
      );
}
