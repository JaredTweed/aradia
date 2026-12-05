import 'package:flutter/material.dart';

class RatingWidget extends StatelessWidget {
  final double rating;
  final double size;
  const RatingWidget({
    super.key,
    this.rating = 0.0,
    this.size = 14,
  });

  @override
  Widget build(BuildContext context) {
    final value = rating.isFinite ? rating.clamp(0.0, 5.0) : 0.0;
    return Semantics(
      label: '${value.toStringAsFixed(1)} out of 5 stars',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < 5; i++)
            if (i < value.floor())
              Icon(
                Icons.star,
                color: Theme.of(context).colorScheme.primary,
                size: size,
              )
            else if (i == value.floor() && value % 1 != 0)
              Icon(
                Icons.star_half,
                color: Theme.of(context).colorScheme.primary,
                size: size,
              )
            else
              Icon(
                Icons.star_border,
                color: Theme.of(context).colorScheme.primary,
                size: size,
              ),
        ],
      ),
    );
  }
}
