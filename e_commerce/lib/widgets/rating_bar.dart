import 'package:flutter/material.dart';

class RatingBar extends StatelessWidget {
  final double rating;
  final double size;
  final Color color;

  const RatingBar({
    super.key,
    required this.rating,
    this.size = 20,
    this.color = Colors.amber,
    required int reviewCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < rating.floor() ? Icons.star : Icons.star_border,
          size: size,
          color: color,
        );
      }),
    );
  }
}
