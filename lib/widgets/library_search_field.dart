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
  Widget build(BuildContext context) => TextField(
        controller: controller,
        readOnly: readOnly,
        autofocus: autofocus,
        onTap: onTap,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: readOnly
              ? const Icon(Icons.tune)
              : IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () => onSubmitted?.call(controller?.text ?? '')),
        ),
      );
}
