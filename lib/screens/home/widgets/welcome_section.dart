import 'package:flutter/material.dart';

class WelcomeSection extends StatelessWidget {
  final ThemeData theme;
  const WelcomeSection({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
            ? 'Good afternoon'
            : 'Good evening';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(greeting, style: theme.textTheme.displaySmall),
        const SizedBox(height: 12),
        Text('Discover your next favorite audiobook',
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}
