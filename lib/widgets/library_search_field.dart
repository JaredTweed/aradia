import 'package:flutter/material.dart';

/// The same search affordance in the library header and search results.
class LibrarySearchField extends StatelessWidget {
  final TextEditingController? controller;
  final bool readOnly;
  final bool autofocus;
  final VoidCallback? onTap;
  final ValueChanged<String>? onSubmitted;
  final String hint;

  const LibrarySearchField(
      {super.key,
      this.controller,
      this.readOnly = false,
      this.autofocus = false,
      this.onTap,
      this.onSubmitted,
      this.hint = 'Search LibriVox'});

  @override
  Widget build(BuildContext context) {
    if (readOnly) {
      final theme = Theme.of(context);
      return SizedBox(
        width: double.infinity,
        child: FilledButton.tonal(
          style: FilledButton.styleFrom(
            alignment: AlignmentDirectional.centerStart,
            backgroundColor: theme.colorScheme.surfaceContainerHigh,
            foregroundColor: theme.colorScheme.onSurfaceVariant,
            textStyle: theme.textTheme.bodyLarge,
          ),
          onPressed: onTap,
          child: Row(children: [
            const Icon(Icons.search),
            const SizedBox(width: 12),
            Flexible(
                child:
                    Text(hint, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
        ),
      );
    }
    return SearchBar(
      controller: controller,
      autoFocus: autofocus,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      hintText: hint,
      leading: const Icon(Icons.search),
      trailing: [
        IconButton(
          tooltip: 'Search',
          icon: const Icon(Icons.arrow_forward),
          onPressed: () => onSubmitted?.call(controller?.text ?? ''),
        ),
      ],
    );
  }
}
